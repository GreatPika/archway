package main

import (
	"context"
	"slices"

	"github.com/microsoft/TypeScript/tsc/internal/ast"
	"github.com/microsoft/TypeScript/tsc/internal/checker"
	"github.com/microsoft/TypeScript/tsc/internal/compiler"
	"github.com/microsoft/TypeScript/tsc/internal/core"
	"github.com/microsoft/TypeScript/tsc/internal/module"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
)

// Resolution augments the charged, ordered inventory; local calls remain marked
// as non-dependencies so the terminal position receipt still covers every site.
// No package provenance or permission is inferred by this compiler peer.
func resolveOccurrences(ctx context.Context, program *compiler.Program, host compiler.CompilerHost, source *ast.SourceFile, result sourceOccurrences) (sourceOccurrences, error) {
	c, release := program.GetTypeCheckerForFile(ctx, source)
	defer release()
	resolver := module.NewResolverWithOptions(resolutionHost{host, program.BaseDirectory()}, program.Options(), "", "", module.ResolverOptions{})
	gapIndex := 0
	// Bound newly retained alias data before growing output slices. These are
	// lower-bound JSON costs; the shared writer still checks the full frame.
	metadataBudget := outputSizer{remaining: frameLimit}
	for i := range result.Occurrences {
		site := &result.Occurrences[i]
		if site.Candidate {
			site.Binding = requireBinding(c, site.container)
			if site.Binding == "local" {
				site.Gap = ""
				continue
			}
			if site.Binding == "uncertain" {
				site.Gap = "uncertain_binding"
				continue
			}
		}
		if site.Gap != "" {
			continue
		}
		for gapIndex < len(result.Gaps) && result.Gaps[gapIndex].End < site.Start {
			gapIndex++
		}
		if gapIndex < len(result.Gaps) && result.Gaps[gapIndex].Start < site.End && result.Gaps[gapIndex].End >= site.Start {
			site.Gap = "syntax"
			continue
		}
		if site.Reference != "" {
			resolveReference(program, source, site)
			if err := chargeTarget(&metadataBudget, site); err != nil {
				return result, err
			}
			continue
		}
		if site.operand == nil || site.Specifier == nil {
			site.Gap = "missing_operand"
			continue
		}
		if ast.IsSourcePhaseImport(site.operand.Parent) {
			site.Gap = "unsupported_language"
			continue
		}
		mode := program.GetModeForUsageLocation(source, site.operand)
		if site.Kind == "require" {
			mode = core.ResolutionModeCommonJS
		}
		site.Mode = resolutionMode(mode)
		resolved := program.GetResolvedModule(source, *site.Specifier, mode)
		// TypeScript does not put ordinary TS require calls in its module list.
		// Resolve that bound literal explicitly with the native CommonJS resolver.
		if resolved == nil {
			var err error
			resolved, _, err = resolver.ResolveModuleName(*site.Specifier, source.FileName(), mode, program.GetRedirectForResolution(source))
			if err != nil {
				site.Gap = "unsupported_resolution"
				continue
			}
		}
		if !resolved.IsResolved() {
			site.Gap = "unresolved"
			// An ambient symbol can supply typing without a selected file or
			// package. Retain that native distinction; no builtin is inferred.
			if symbol := c.GetSymbolAtLocation(site.operand); symbol != nil {
				for _, declaration := range symbol.Declarations() {
					if declaration.Kind == ast.KindModuleDeclaration && globalAmbientDeclaration(declaration) {
						site.Gap = "ambient_module"
						break
					}
				}
			}
			continue
		}
		site.Target = resolved.ResolvedFileName.AsString()
		site.OriginalPath = resolved.OriginalPath.AsString()
		if site.OriginalPath == "" {
			site.OriginalPath = site.Target
		}
		if selected := program.GetSourceFileForResolvedModule(resolved); selected != nil {
			if selected.FileName().AsString() != site.Target {
				if err := metadataBudget.text(site.Target); err != nil {
					return result, err
				}
				site.Aliases = append(site.Aliases, site.Target)
				site.Target = selected.FileName().AsString()
			}
			for _, alias := range program.GetRedirectTargets(selected.PathKey()) {
				// The native redirect list contains distinct file paths. Skip the
				// resolved path already retained when the selected file redirected.
				if selected.FileName() != resolved.ResolvedFileName && alias == resolved.ResolvedFileName {
					continue
				}
				if err := metadataBudget.text(alias.AsString()); err != nil {
					return result, err
				}
				site.Aliases = append(site.Aliases, alias.AsString())
			}
		}
		slices.Sort(site.Aliases)
		if err := chargeTarget(&metadataBudget, site); err != nil {
			return result, err
		}
	}
	return result, nil
}

type resolutionHost struct {
	compiler.CompilerHost
	directory tspath.RootedDirectoryPath
}

func (h resolutionHost) GetCurrentDirectory() tspath.RootedDirectoryPath { return h.directory }

func resolutionMode(mode core.ResolutionMode) string {
	switch mode {
	case core.ResolutionModeCommonJS:
		return "require"
	case core.ResolutionModeESM:
		return "import"
	default:
		return "default"
	}
}

func requireBinding(c *checker.Checker, call *ast.Node) string {
	if call == nil || !ast.IsCallExpression(call) {
		return "uncertain"
	}
	for node := call; node != nil; node = node.Parent {
		if node.Kind == ast.KindWithStatement {
			return "uncertain"
		}
	}
	symbol := c.GetSymbolAtLocation(call.AsCallExpression().Expression)
	if symbol == nil {
		return "global"
	}
	if len(symbol.Declarations()) == 0 {
		return "uncertain"
	}
	for _, declaration := range symbol.Declarations() {
		if !globalAmbientDeclaration(declaration) {
			return "local"
		}
	}
	return "global"
}

// Only an ambient declaration in global scope describes the host's require.
// Parameters, imports, runtime globals and ambient module locals are bindings.
func globalAmbientDeclaration(declaration *ast.Node) bool {
	source := ast.GetSourceFileOfNode(declaration)
	if source == nil || (!source.IsDeclarationFile && declaration.Flags&ast.NodeFlagsAmbient == 0) {
		return false
	}
	for node := declaration.Parent; node != nil; node = node.Parent {
		if ast.IsSourceFile(node) {
			return !ast.IsExternalOrCommonJSModule(node.AsSourceFile())
		}
		if ast.IsGlobalScopeAugmentation(node) {
			return true
		}
		if ast.IsModuleDeclaration(node) || ast.IsFunctionLike(node) || node.Kind == ast.KindBlock {
			return false
		}
	}
	return false
}

func resolveReference(program *compiler.Program, source *ast.SourceFile, site *dependencyOccurrence) {
	ref := site.reference
	if ref == nil {
		site.Gap = "unresolved_reference"
		return
	}
	var target *ast.SourceFile
	switch site.Reference {
	case "path":
		site.Mode = "path"
		target = program.GetSourceFileFromReference(source, ref)
	case "lib":
		site.Mode = "lib"
		target = program.GetLibFileFromReference(ref)
	case "types":
		mode := ref.ResolutionMode
		if mode == core.ResolutionModeNone {
			mode = program.GetDefaultResolutionModeForFile(source)
		}
		site.Mode = resolutionMode(mode)
		resolved := program.GetResolvedTypeReferenceDirectiveFromTypeReferenceDirective(ref, source)
		if resolved != nil && resolved.IsResolved() {
			site.Target = resolved.ResolvedFileName.AsString()
			site.OriginalPath = resolved.OriginalPath.AsString()
		}
	}
	if target != nil {
		site.Target = target.FileName().AsString()
	}
	if site.Target == "" {
		site.Gap = "unresolved_reference"
		return
	}
	if site.OriginalPath == "" {
		site.OriginalPath = site.Target
	}
}

func chargeTarget(budget *outputSizer, site *dependencyOccurrence) error {
	if err := budget.text(site.Target); err != nil {
		return err
	}
	return budget.text(site.OriginalPath)
}
