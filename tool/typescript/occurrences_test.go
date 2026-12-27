package main

import (
	"bytes"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"reflect"
	"runtime"
	"strings"
	"testing"

	"github.com/microsoft/TypeScript/tsc/internal/ast"
	"github.com/microsoft/TypeScript/tsc/internal/binder"
	"github.com/microsoft/TypeScript/tsc/internal/core"
	"github.com/microsoft/TypeScript/tsc/internal/parser"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
)

func syntaxSource(name, text string) *ast.SourceFile {
	file := tspath.RootedFilePathFromNormalized("/project/" + name)
	opts := &core.CompilerOptions{Module: core.ModuleKindNodeNext, ModuleDetection: core.ModuleDetectionKindAuto}
	source := parser.ParseSourceFile(ast.SourceFileParseOptions{
		FileName: file, PathKey: tspath.CaseSensitive.PathKey(file.AsPath()),
		ExternalModuleIndicatorOptions: ast.GetExternalModuleIndicatorOptions(file, opts, ast.SourceFileMetaData{}),
	}, text, core.GetScriptKindFromFileName(file))
	binder.BindSourceFile(source)
	return source
}

func inventory(t *testing.T, name, text string) sourceOccurrences {
	t.Helper()
	positions := 0
	actual, err := enumerateOccurrences(syntaxSource(name, text), &positions)
	if err != nil {
		t.Fatal(err)
	}
	if positions != len(actual.Occurrences) {
		t.Fatalf("terminal positions %d do not cover %d sites", positions, len(actual.Occurrences))
	}
	return actual
}

func TestOccurrencesPreserveEveryOperandAndUTF16Location(t *testing.T) {
	// Literal token ranges include quotes; reference ranges include the same
	// quoted operand. Coordinates are zero-based UTF-16, ends are exclusive.
	const text = `/// <reference path="same" />
/// <reference types="same" />
/// <reference lib="same" />
/* 😀 */ import "same";
import type D from "same";
import {type A, type B} from "same";
import {type C, value} from "same";
import Default, {type E} from "same";
import {} from "same";
import * as N from "same";
export type * from "same";
export {type A, type B} from "same";
export {type C, value} from "same";
export * from "same";
import Q = require("same");
import type R = require("same");
type T = import("same").T;
type U = typeof import("same");
const d = import("same");
const r = require("same");
function local(require: any) { return require("same"); }
import "s\u0061me";
// import "comment"; require("comment");
const jsxRuntime = "react/jsx-runtime";
`
	actual := inventory(t, "main.ts", text)
	type expectedSite struct {
		kind                   string
		typeOnly               bool
		start, line, character int
		reference              string
		candidate              bool
	}
	want := []expectedSite{
		{"reference", false, 20, 0, 20, "path", false},
		{"reference", true, 51, 1, 21, "types", false},
		{"reference", true, 80, 2, 19, "lib", false},
		{"import", false, 106, 3, 16, "", false},
		{"import", true, 133, 4, 19, "", false},
		{"import", true, 170, 5, 29, "", false},
		{"import", false, 206, 6, 28, "", false},
		{"import", false, 244, 7, 30, "", false},
		{"import", false, 267, 8, 15, "", false},
		{"import", false, 294, 9, 19, "", false},
		{"export", true, 321, 10, 19, "", false},
		{"export", true, 358, 11, 29, "", false},
		{"export", false, 394, 12, 28, "", false},
		{"export", false, 416, 13, 14, "", false},
		{"require", false, 443, 14, 19, "", false},
		{"require", true, 476, 15, 24, "", false},
		{"import_type", true, 501, 16, 16, "", false},
		{"import_type", true, 535, 17, 23, "", false},
		{"dynamic_import", false, 561, 18, 17, "", false},
		{"require", false, 588, 19, 18, "", true},
		{"require", false, 643, 20, 46, "", true},
		{"import", false, 661, 21, 7, "", false},
	}
	if len(actual.Occurrences) != len(want) {
		t.Fatalf("expected %d separately ordered operands, got %+v", len(want), actual)
	}
	for i, expected := range want {
		site := actual.Occurrences[i]
		spelling := `"same"`
		if i == 21 {
			spelling = `"s\u0061me"`
		}
		if site.Kind != expected.kind || site.TypeOnly != expected.typeOnly || site.Start != expected.start || site.End != expected.start+len(spelling) || site.Line != expected.line || site.Character != expected.character || site.Spelling != spelling || site.Specifier == nil || *site.Specifier != "same" || site.Branch != nil || site.Reference != expected.reference || site.Candidate != expected.candidate || site.Gap != "" {
			t.Errorf("site %d: expected %+v, spelling=%s; got %+v", i, expected, spelling, site)
		}
	}
	if !actual.Module || actual.Declaration || len(actual.Gaps) != 0 {
		t.Fatalf("incorrect module or syntax status: %+v", actual)
	}
}

func TestOccurrencesKeepComputedAndDamagedSitesBesideKnownFacts(t *testing.T) {
	actual := inventory(t, "damaged.ts", "import \"missing\";\nimport(name);\nrequire(prefix + suffix);\nconst broken = ;\nimport \"tail\";")
	if len(actual.Occurrences) != 4 {
		t.Fatalf("known facts or computed sites lost: %+v", actual)
	}
	for _, i := range []int{0, 3} {
		if actual.Occurrences[i].Specifier == nil || actual.Occurrences[i].Gap != "" {
			t.Errorf("unresolved literal confused with syntax damage: %+v", actual.Occurrences[i])
		}
	}
	for _, i := range []int{1, 2} {
		if actual.Occurrences[i].Specifier != nil || actual.Occurrences[i].Gap != "computed_operand" {
			t.Errorf("computed dependency fabricated: %+v", actual.Occurrences[i])
		}
	}
	if len(actual.Gaps) != 1 || actual.Gaps[0].Kind != "syntax" || actual.Gaps[0].Code != 1109 || actual.Gaps[0].Start != 73 || actual.Gaps[0].End != 74 {
		t.Fatalf("expected localized native syntax diagnostic 1109 at [73,74), got %+v", actual.Gaps)
	}
}

func TestOccurrencesPreserveNativeModuleIdentityAcrossSuffixes(t *testing.T) {
	for _, test := range []struct {
		name, text          string
		module, declaration bool
		count               int
	}{
		{"script.ts", "const x = 1;", false, false, 0},
		{"module.ts", "export {};", true, false, 0},
		{"main.mts", "const x = 1;", true, false, 0},
		{"main.cts", "const x = 1;", true, false, 0},
		{"view.tsx", `const view = <div>{import("same")}</div>;`, false, false, 1},
		{"ambient.d.ts", `declare module "ambient" { import X = require("same"); }`, false, true, 1},
		{"module.d.mts", `export type X = import("same").X;`, true, true, 1},
		{"ambient.d.cts", `declare const x: number;`, false, true, 0},
	} {
		t.Run(test.name, func(t *testing.T) {
			actual := inventory(t, test.name, test.text)
			if actual.Module != test.module || actual.Declaration != test.declaration || len(actual.Occurrences) != test.count || len(actual.Gaps) != 0 {
				t.Fatalf("expected module=%v declaration=%v count=%d, got %+v", test.module, test.declaration, test.count, actual)
			}
		})
	}
}

func TestOccurrencesRejectPositionOverflowBeforeProducingExcess(t *testing.T) {
	positions := positionLimit - 1
	actual, err := enumerateOccurrences(syntaxSource("main.ts", `import "first"; import "excess";`), &positions)
	if err == nil || !strings.Contains(err.Error(), "position limit") || positions != positionLimit || len(actual.Occurrences) != 1 {
		t.Fatalf("position overflow must stop before retaining excess: count=%d result=%+v error=%v", positions, actual, err)
	}
}

func TestOccurrencesIgnoreNonDependenciesAndKeepNestedOrder(t *testing.T) {
	actual := inventory(t, "main.ts", "// require('comment')\nconst s = \"import('text')\"; obj.require('property');\nimport(require('nested')); import(`literal`); import(`computed${name}`);")
	kinds, gaps := []string{}, []string{}
	for _, site := range actual.Occurrences {
		kinds = append(kinds, site.Kind)
		gaps = append(gaps, site.Gap)
	}
	if !reflect.DeepEqual(kinds, []string{"dynamic_import", "require", "dynamic_import", "dynamic_import"}) || !reflect.DeepEqual(gaps, []string{"computed_operand", "", "", "computed_operand"}) {
		t.Fatalf("non-dependency, nested or template behavior differs: %+v", actual)
	}
	if actual.Occurrences[2].Specifier == nil || *actual.Occurrences[2].Specifier != "literal" || actual.Occurrences[2].Spelling != "`literal`" {
		t.Fatalf("literal template spelling lost: %+v", actual.Occurrences[2])
	}
}

// This is the real producer from the review witness, not a fabricated position
// list. Allocation is measured only at the shared output boundary after parsing.
func TestNestedComputedOutputHonorsBudgetBeforeAllocation(t *testing.T) {
	padding := strings.Repeat("a", 131072)
	for _, depth := range []int{1, 128} {
		t.Run(fmt.Sprint(depth), func(t *testing.T) {
			text := strings.Repeat("import(", depth) + `name + "` + padding + `"` + strings.Repeat(")", depth) + ";"
			result := inventory(t, "main.ts", text)
			if len(result.Occurrences) != depth {
				t.Fatalf("producer expected %d sites, got %d", depth, len(result.Occurrences))
			}
			var output bytes.Buffer
			s := session{output: &output}
			var before, after runtime.MemStats
			runtime.ReadMemStats(&before)
			err := s.write("result", result)
			runtime.ReadMemStats(&after)
			allocated := after.TotalAlloc - before.TotalAlloc
			if allocated > frameLimit {
				t.Errorf("output allocated %d bytes before enforcing the %d-byte frame budget", allocated, frameLimit)
			}
			if depth == 128 {
				if err == nil || !strings.Contains(err.Error(), "compiler output limit") || output.Len() != 0 || s.outputBytes != 0 {
					t.Fatalf("oversized producer must issue no frame: error=%v bytes=%d charged=%d", err, output.Len(), s.outputBytes)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			var size uint32
			if err := binary.Read(&output, binary.BigEndian, &size); err != nil {
				t.Fatal(err)
			}
			var frame struct {
				Payload struct {
					Positions []struct {
						Spelling string `json:"spelling"`
					} `json:"positions"`
				} `json:"payload"`
			}
			if err := json.Unmarshal(output.Bytes(), &frame); err != nil {
				t.Fatal(err)
			}
			if int(size) != output.Len() || len(frame.Payload.Positions) != 1 || frame.Payload.Positions[0].Spelling != `name + "`+padding+`"` {
				t.Fatal("legal paired control lost its exact operand spelling")
			}
		})
	}
}
