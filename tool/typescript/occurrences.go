package main

import (
	"cmp"
	"fmt"
	"slices"

	"github.com/microsoft/TypeScript/tsc/internal/ast"
	"github.com/microsoft/TypeScript/tsc/internal/scanner"
)

const positionLimit = 100000

type dependencyOccurrence struct {
	Kind         string   `json:"kind"`
	TypeOnly     bool     `json:"type_only"`
	Specifier    *string  `json:"specifier"`
	Spelling     string   `json:"spelling"`
	Branch       *string  `json:"branch"`
	Start        int      `json:"start"`
	End          int      `json:"end"`
	Line         int      `json:"line"`
	Character    int      `json:"character"`
	Reference    string   `json:"reference,omitempty"`
	Candidate    bool     `json:"candidate"`
	Gap          string   `json:"gap,omitempty"`
	Mode         string   `json:"mode,omitempty"`
	Target       string   `json:"target,omitempty"`
	OriginalPath string   `json:"original_path,omitempty"`
	Aliases      []string `json:"aliases,omitempty"`
	Binding      string   `json:"binding,omitempty"`
	operand      *ast.Node
	container    *ast.Node
	reference    *ast.FileReference
}

type syntaxGap struct {
	Kind  string `json:"kind"`
	Code  int32  `json:"code"`
	Start int    `json:"start"`
	End   int    `json:"end"`
}

type sourceOccurrences struct {
	Source      string                 `json:"source"`
	Module      bool                   `json:"module"`
	Declaration bool                   `json:"declaration"`
	Occurrences []dependencyOccurrence `json:"positions"`
	Refusals    []map[string]string    `json:"refusals"`
	Gaps        []syntaxGap            `json:"gaps"`
}

// Ranges include the operand token (including quotes) and use zero-based
// UTF-16 offsets. Native nodes remain private for the subsequent binding pass.
func enumerateOccurrences(source *ast.SourceFile, positions *int) (sourceOccurrences, error) {
	result := sourceOccurrences{
		Source: source.FileName().AsString(), Module: ast.IsExternalOrCommonJSModule(source),
		Declaration: source.IsDeclarationFile, Occurrences: []dependencyOccurrence{}, Gaps: []syntaxGap{},
	}
	collector := occurrenceCollector{source: source, result: &result, positions: positions}
	for _, group := range []struct {
		kind       string
		references []*ast.FileReference
	}{
		{"path", source.ReferencedFiles}, {"types", source.TypeReferenceDirectives}, {"lib", source.LibReferenceDirectives},
	} {
		for _, reference := range group.references {
			value := reference.FileName
			collector.add(dependencyOccurrence{Kind: "reference", TypeOnly: group.kind != "path", Specifier: &value, Reference: group.kind, reference: reference}, reference.Pos()-1, reference.End()+1)
			if collector.err != nil {
				return result, collector.err
			}
		}
	}
	source.AsNode().ForEachChild(collector.visit)
	// Native reference groups are separated by kind; merge those and nested
	// operand sites by source position without collapsing identical literals.
	slices.SortStableFunc(result.Occurrences, func(a, b dependencyOccurrence) int { return cmp.Compare(a.Start, b.Start) })
	for _, diagnostic := range source.Diagnostics() {
		result.Gaps = append(result.Gaps, syntaxGap{Kind: "syntax", Code: diagnostic.Code(), Start: source.GetPositionMap().UTF8ToUTF16(diagnostic.Pos()), End: source.GetPositionMap().UTF8ToUTF16(diagnostic.End())})
	}
	return result, collector.err
}

type occurrenceCollector struct {
	source    *ast.SourceFile
	result    *sourceOccurrences
	positions *int
	err       error
}

func (c *occurrenceCollector) add(site dependencyOccurrence, start, end int) {
	if c.err != nil {
		return
	}
	if *c.positions >= positionLimit {
		c.err = fmt.Errorf("compiler position limit")
		return
	}
	if start < 0 || end < start || end > len(c.source.Text()) {
		c.err = fmt.Errorf("invalid compiler operand range")
		return
	}
	// Charge before retaining a dependency position or constructing its spelling.
	*c.positions++
	mapping := c.source.GetPositionMap()
	site.Start, site.End = mapping.UTF8ToUTF16(start), mapping.UTF8ToUTF16(end)
	site.Line = scanner.GetECMALineOfPosition(c.source, start)
	site.Character = site.Start - mapping.UTF8ToUTF16(int(c.source.ECMALineMap()[site.Line]))
	site.Spelling = c.source.Text()[start:end]
	c.result.Occurrences = append(c.result.Occurrences, site)
}

func (c *occurrenceCollector) operand(site dependencyOccurrence, operand, container *ast.Node) {
	site.operand = operand
	site.container = container
	if operand == nil {
		site.Gap = "missing_operand"
		c.add(site, scanner.GetTokenPosOfNode(container, c.source, false), container.End())
		return
	}
	start := scanner.GetTokenPosOfNode(operand, c.source, false)
	if start == operand.End() {
		site.Gap = "syntax"
	} else if ast.IsStringLiteralLike(operand) {
		value := operand.Text()
		site.Specifier = &value
	} else {
		site.Gap = "computed_operand"
	}
	c.add(site, start, operand.End())
}

func (c *occurrenceCollector) visit(node *ast.Node) bool {
	if c.err != nil {
		return true
	}
	switch node.Kind {
	case ast.KindImportDeclaration:
		declaration := node.AsImportDeclaration()
		typeOnly := false
		if clause := declaration.ImportClause; clause != nil {
			typeOnly = clause.IsTypeOnly() || (clause.Name() == nil && allTypeOnly(clause.AsImportClause().NamedBindings))
		}
		c.operand(dependencyOccurrence{Kind: "import", TypeOnly: typeOnly}, declaration.ModuleSpecifier, node)
	case ast.KindExportDeclaration:
		declaration := node.AsExportDeclaration()
		if declaration.ModuleSpecifier != nil {
			c.operand(dependencyOccurrence{Kind: "export", TypeOnly: declaration.IsTypeOnly || allTypeOnly(declaration.ExportClause)}, declaration.ModuleSpecifier, node)
		}
	case ast.KindImportEqualsDeclaration:
		if ast.IsExternalModuleImportEqualsDeclaration(node) {
			c.operand(dependencyOccurrence{Kind: "require", TypeOnly: node.IsTypeOnly()}, ast.GetExternalModuleImportEqualsDeclarationExpression(node), node)
		}
	case ast.KindImportType:
		argument := node.AsImportTypeNode().Argument
		if argument != nil && ast.IsLiteralTypeNode(argument) {
			argument = argument.AsLiteralTypeNode().Literal
		}
		c.operand(dependencyOccurrence{Kind: "import_type", TypeOnly: true}, argument, node)
	case ast.KindCallExpression:
		call := node.AsCallExpression()
		dynamic := call.Expression.Kind == ast.KindImportKeyword
		require := ast.IsIdentifier(call.Expression) && call.Expression.Text() == "require"
		if dynamic || require {
			kind := "dynamic_import"
			if require {
				kind = "require"
			}
			var argument *ast.Node
			if call.Arguments != nil && len(call.Arguments.Nodes) != 0 {
				argument = call.Arguments.Nodes[0]
			}
			c.operand(dependencyOccurrence{Kind: kind, Candidate: require}, argument, node)
		}
	}
	if c.err != nil {
		return true
	}
	return node.ForEachChild(c.visit)
}

func allTypeOnly(bindings *ast.Node) bool {
	if bindings == nil || (!ast.IsNamedImports(bindings) && !ast.IsNamedExports(bindings)) {
		return false
	}
	elements := bindings.Elements()
	if len(elements) == 0 {
		return false
	}
	for _, element := range elements {
		if !element.IsTypeOnly() {
			return false
		}
	}
	return true
}
