package main

import (
	"context"
	"fmt"

	"github.com/microsoft/TypeScript/tsc/internal/ast"
	"github.com/microsoft/TypeScript/tsc/internal/bundled"
	"github.com/microsoft/TypeScript/tsc/internal/compiler"
)

// An issued cell carries only compiler identity, never a policy decision.
type acquisitionCell struct {
	Context string `json:"context"`
	Config  string `json:"config"`
	Source  string `json:"source"`
}

type acquiredCell struct {
	Context     string      `json:"context"`
	Config      string      `json:"config"`
	Source      string      `json:"source"`
	First       int         `json:"first"`
	Count       int         `json:"count"`
	Module      bool        `json:"module"`
	Declaration bool        `json:"declaration"`
	Ambient     bool        `json:"ambient"`
	Gaps        []syntaxGap `json:"gaps"`
}

type acquisitionResult struct {
	Cells     []acquiredCell         `json:"cells"`
	Positions []dependencyOccurrence `json:"positions"`
	Refusals  []map[string]string    `json:"refusals"`
}

// Reconstruct first. The host must confirm the original observations and the
// full descriptor/membership closure before any source is read or bound.
func compilerAcquisition(s *session, config string, cells []acquisitionCell) (any, error) {
	if !virtualPath(config) || cells == nil || len(cells) > 16384 {
		return nil, fmt.Errorf("invalid issued acquisition cells")
	}
	v, err := compilerFilesystem(s)
	if err != nil {
		return nil, err
	}
	// Reuse the exact reconstructed options when creating each program. A
	// second parse after the approval barrier could select changed options.
	parsedContexts := map[string]*parsedConfig{}
	expansion, err := discoverConfigs(v, config, parsedContexts)
	if err != nil {
		return nil, err
	}
	if v.err != nil {
		return nil, v.err
	}
	expansion.Refusals = append(expansion.Refusals, v.refusals...)
	if err := validateAcquisitionCells(expansion, cells); err != nil {
		return nil, err
	}
	if s.hostRequests >= 200000 {
		return nil, fmt.Errorf("compiler probe limit")
	}
	s.hostRequests++
	if err := s.write("host_request", map[string]any{"operation": "reconstruction", "expansion": expansion}); err != nil {
		return nil, err
	}
	frame, err := s.readHostReply()
	if err != nil {
		return nil, err
	}
	var reply hostReply
	if err := decode(frame.Payload, &reply); err != nil {
		return nil, err
	}
	if err := validateHostReply("case_sensitive", frame.Payload, reply); err != nil || reply.Value != true {
		return nil, fmt.Errorf("reconstruction was not confirmed")
	}
	result := acquisitionResult{Cells: []acquiredCell{}, Positions: []dependencyOccurrence{}, Refusals: []map[string]string{}}
	ctx := context.Background()
	for first := 0; first < len(cells); {
		last := first + 1
		for last < len(cells) && cells[last].Context == cells[first].Context {
			last++
		}
		filesystem := bundled.WrapFS(v)
		parsed := parsedContexts[cells[first].Config]
		if parsed == nil {
			return nil, fmt.Errorf("missing reconstructed configuration")
		}
		host := compiler.NewCompilerHost(filesystem, bundled.LibPath(), nil, nil, nil)
		program, err := compiler.NewProgram(ctx, compiler.ProgramOptions{Config: parsed.options, Host: host})
		if err != nil {
			return nil, err
		}
		for _, cell := range cells[first:last] {
			source, err := sourceForCell(program, parsed, cell.Source)
			if err != nil {
				return nil, err
			}
			program.GetBindDiagnostics(ctx, source)
			occurrences, err := enumerateOccurrences(source, &s.positions)
			if err != nil {
				return nil, err
			}
			occurrences, err = resolveOccurrences(ctx, program, host, source, occurrences)
			if err != nil {
				return nil, err
			}
			if v.err != nil {
				return nil, v.err
			}
			result.Cells = append(result.Cells, acquiredCell{Context: cell.Context, Config: cell.Config, Source: cell.Source, First: len(result.Positions), Count: len(occurrences.Occurrences), Module: occurrences.Module, Declaration: occurrences.Declaration, Ambient: ambientSource(source), Gaps: occurrences.Gaps})
			result.Positions = append(result.Positions, occurrences.Occurrences...)
		}
		first = last
	}
	result.Refusals = append(result.Refusals, v.refusals...)
	return result, nil
}

func sourceForCell(program *compiler.Program, config *parsedConfig, canonical string) (*ast.SourceFile, error) {
	var source *ast.SourceFile
	for _, name := range config.roots[canonical] {
		candidate := program.GetSourceFile(name)
		if candidate != nil {
			// Distinct native roots can bind relative imports differently even
			// when they share bytes. A canonical cell cannot choose one silently.
			if source != nil && source != candidate {
				return nil, fmt.Errorf("ambiguous compiler source roots")
			}
			source = candidate
		}
	}
	if source == nil {
		return nil, fmt.Errorf("source outside compiler context")
	}
	return source, nil
}

// Issuance may omit excluded/noncandidate files, but may not invent membership,
// duplicate slots, reorder contexts or merge identities across configurations.
func validateAcquisitionCells(expansion configExpansion, cells []acquisitionCell) error {
	index := 0
	for _, descriptor := range expansion.Contexts {
		members := make(map[string]bool, len(descriptor.Files))
		for _, file := range descriptor.Files {
			members[file] = true
		}
		previous, identity := "", ""
		for index < len(cells) && cells[index].Config == descriptor.Config {
			cell := cells[index]
			if cell.Context == "" || !virtualPath(cell.Source) || !members[cell.Source] || cell.Source <= previous || (identity != "" && identity != cell.Context) {
				return fmt.Errorf("invalid acquisition membership or order")
			}
			previous, identity = cell.Source, cell.Context
			index++
		}
	}
	if index != len(cells) {
		return fmt.Errorf("unknown acquisition context")
	}
	identities := map[string]string{}
	for _, cell := range cells {
		if previous := identities[cell.Context]; previous != "" && previous != cell.Config {
			return fmt.Errorf("conflicting acquisition identity")
		}
		identities[cell.Context] = cell.Config
	}
	return nil
}

func ambientSource(source *ast.SourceFile) bool {
	if source.Statements == nil {
		return false
	}
	ambient := false
	for _, node := range source.Statements.Nodes {
		if node.Flags&ast.NodeFlagsAmbient != 0 {
			ambient = true
		} else if node.Kind != ast.KindEmptyStatement {
			return false
		}
	}
	return ambient
}
