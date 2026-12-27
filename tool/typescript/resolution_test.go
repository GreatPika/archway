package main

import (
	"context"
	"strings"
	"testing"

	"github.com/microsoft/TypeScript/tsc/internal/bundled"
	"github.com/microsoft/TypeScript/tsc/internal/compiler"
	"github.com/microsoft/TypeScript/tsc/internal/core"
	"github.com/microsoft/TypeScript/tsc/internal/module"
	"github.com/microsoft/TypeScript/tsc/internal/tsoptions"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
	"github.com/microsoft/TypeScript/tsc/internal/vfs/vfstest"
)

func semanticProgram(t *testing.T, files map[string]any, configName string) (*compiler.Program, compiler.CompilerHost) {
	t.Helper()
	fs := bundled.WrapFS(vfstest.FromMap(files, tspath.CaseSensitive))
	config, diagnostics := tsoptions.GetParsedCommandLineOfConfigFile(tspath.RootedFilePathFromNormalized(configName), nil, nil, tsoptions.NewDefaultParseConfigHost(fs), nil)
	if config == nil || len(diagnostics) != 0 {
		t.Fatalf("config setup: %v", diagnostics)
	}
	host := compiler.NewCompilerHost(fs, bundled.LibPath(), nil, nil, nil)
	program, err := compiler.NewProgram(context.Background(), compiler.ProgramOptions{Config: config, Host: host})
	if err != nil {
		t.Fatal(err)
	}
	return program, host
}

func semanticSites(t *testing.T, program *compiler.Program, host compiler.CompilerHost, name string) sourceOccurrences {
	t.Helper()
	source := program.GetSourceFile(tspath.RootedFilePathFromNormalized(name))
	if source == nil {
		t.Fatalf("missing source %s", name)
	}
	program.GetBindDiagnostics(context.Background(), source)
	positions := 0
	result, err := enumerateOccurrences(source, &positions)
	if err != nil {
		t.Fatal(err)
	}
	result, err = resolveOccurrences(context.Background(), program, host, source, result)
	if err != nil {
		t.Fatal(err)
	}
	return result
}

func TestResolutionRequireBindingAndNativeModes(t *testing.T) {
	files := map[string]any{
		"/project/tsconfig.json": `{"compilerOptions":{"noLib":true,"module":"nodenext","moduleDetection":"legacy"},"files":["main.mts","script.ts","ambient.d.ts"]}`,
		"/project/main.mts": `/* 😀 */ import "dual";
const m = require('./lib/db');
function parameter(require: any) { return require('./lib/db'); }
{ const require = (s: string) => s; require('./lib/db'); }
import R = require('dual');
const d = import('dual');
export type {T} from 'dual';
type T = import('dual').T;
require(name); import(name);
import 'missing';
const broken = ;
import './lib/db.js';`,
		"/project/lib/db.ts":                      "export const db = 1;",
		"/project/node_modules/dual/package.json": `{"name":"dual","version":"1.0.0","exports":{"import":"./esm.d.mts","require":"./cjs.d.cts"}}`,
		"/project/node_modules/dual/esm.d.mts":    "export interface T {}",
		"/project/node_modules/dual/cjs.d.cts":    "export interface T {}",
		"/project/script.ts":                      "const m = require('./lib/db');",
		"/project/ambient.d.ts":                   `declare function require(s: string): any; declare module "ambient" { export interface X {} }`,
	}
	program, host := semanticProgram(t, files, "/project/tsconfig.json")
	result := semanticSites(t, program, host, "/project/main.mts")
	want := []struct{ mode, target, binding, gap string }{
		{"import", "/project/node_modules/dual/esm.d.mts", "", ""},
		{"require", "/project/lib/db.ts", "global", ""},
		{"", "", "local", ""}, {"", "", "local", ""},
		{"require", "/project/node_modules/dual/cjs.d.cts", "", ""},
		{"import", "/project/node_modules/dual/esm.d.mts", "", ""},
		{"import", "/project/node_modules/dual/esm.d.mts", "", ""},
		{"import", "/project/node_modules/dual/esm.d.mts", "", ""},
		{"", "", "global", "computed_operand"}, {"", "", "", "computed_operand"},
		{"import", "", "", "unresolved"},
		{"import", "/project/lib/db.ts", "", ""},
	}
	if len(result.Occurrences) != len(want) {
		t.Fatalf("expected %d ordered sites, got %+v", len(want), result)
	}
	for i, expected := range want {
		site := result.Occurrences[i]
		if site.Mode != expected.mode || site.Target != expected.target || site.Binding != expected.binding || site.Gap != expected.gap {
			t.Errorf("site %d expected %+v, got %+v", i, expected, site)
		}
	}
	if result.Occurrences[0].Start != 16 || result.Occurrences[0].End != 22 || result.Occurrences[0].Spelling != `"dual"` || !result.Occurrences[6].TypeOnly || !result.Occurrences[7].TypeOnly || len(result.Gaps) == 0 {
		t.Errorf("syntax, type-only or UTF16 evidence lost: %+v", result)
	}
	script := semanticSites(t, program, host, "/project/script.ts")
	if script.Module || script.Declaration || script.Occurrences[0].Target != "/project/lib/db.ts" {
		t.Errorf("script's known require target lost: %+v", script)
	}
	ambient := semanticSites(t, program, host, "/project/ambient.d.ts")
	if ambient.Module || !ambient.Declaration || len(ambient.Occurrences) != 0 {
		t.Errorf("ambient declaration became an implementation script: %+v", ambient)
	}
}

func TestResolutionAliasesReferencesAndEverySuffix(t *testing.T) {
	files := map[string]any{
		"/project/tsconfig.json": `{"compilerOptions":{"module":"nodenext","paths":{"alias":["./lib/value.ts"]}},"files":["main.ts","view.tsx","main.cts","main.mts","ambient.d.ts","module.d.mts","module.d.cts"]}`,
		"/project/main.ts": `/// <reference path="./lib/value.ts" />
/// <reference types="node" />
/// <reference lib="es2015.promise" />
import "alias"; export * from "alias"; import type {T} from "alias";
import E = require("alias"); type T = import("alias").T; import("alias"); require("alias");
import "alias"; // require("comment")
`,
		"/project/lib/value.ts":                        "export interface T {}",
		"/project/node_modules/@types/node/index.d.ts": "declare const process: any;",
		"/project/view.tsx":                            `export const view = <div>{import("alias")}</div>;`,
		"/project/main.cts":                            `import "alias";`,
		"/project/main.mts":                            `import "alias";`,
		"/project/ambient.d.ts":                        `declare module "ambient" { import X = require("alias"); }`,
		"/project/module.d.mts":                        `export type X = import("alias").T;`,
		"/project/module.d.cts":                        `export type X = import("alias").T;`,
	}
	program, host := semanticProgram(t, files, "/project/tsconfig.json")
	result := semanticSites(t, program, host, "/project/main.ts")
	targets := []string{"/project/lib/value.ts", "/project/node_modules/@types/node/index.d.ts", bundled.LibPath().ResolveFile("lib.es2015.promise.d.ts").AsString()}
	if len(result.Occurrences) != 11 {
		t.Fatalf("wrong inventory: %+v", result)
	}
	for i, site := range result.Occurrences {
		want := "/project/lib/value.ts"
		if i < 3 {
			want = targets[i]
		}
		if site.Target != want || site.Gap != "" {
			t.Errorf("site %d expected target %s, got %+v", i, want, site)
		}
	}
	for _, name := range []string{"view.tsx", "main.cts", "main.mts", "ambient.d.ts", "module.d.mts", "module.d.cts"} {
		t.Run(name, func(t *testing.T) {
			actual := semanticSites(t, program, host, "/project/"+name)
			if len(actual.Occurrences) != 1 || actual.Occurrences[0].Target != "/project/lib/value.ts" {
				t.Fatalf("suffix target lost: %+v", actual)
			}
		})
	}
}

// This oracle calls the pinned native resolver directly, outside the occurrence
// collector and peer, and requires compiler-issued trace records and exact files.
func TestNativeResolutionTraceIndependentlySelectsConditionalTargets(t *testing.T) {
	files := map[string]any{
		"/project/tsconfig.json":                  `{"compilerOptions":{"noLib":true,"module":"nodenext","traceResolution":true,"paths":{"alias":["./lib/db.ts"]}},"files":["main.mts"],"references":[{"path":"./reference"}]}`,
		"/project/main.mts":                       "export {};",
		"/project/node_modules/dual/package.json": `{"exports":{"import":"./esm.d.mts","require":"./cjs.d.cts"}}`,
		"/project/node_modules/dual/esm.d.mts":    "export {};", "/project/node_modules/dual/cjs.d.cts": "export {};",
		"/project/lib/db.ts":                           "export {};",
		"/project/node_modules/@types/node/index.d.ts": "declare const process: any;",
		"/project/node_modules/reference":              vfstest.Symlink("/project/reference"),
		"/project/reference/tsconfig.json":             `{"compilerOptions":{"composite":true,"outDir":"dist"},"files":["index.ts"]}`,
		"/project/reference/package.json":              `{"name":"reference","version":"1.0.0","types":"dist/index.d.ts"}`,
		"/project/reference/index.ts":                  "export {};",
		"/project/reference/dist/index.d.ts":           "export {};",
	}
	program, host := semanticProgram(t, files, "/project/tsconfig.json")
	resolver := module.NewResolverWithOptions(nativeTraceHost{host}, program.Options(), "", "", module.ResolverOptions{})
	for _, test := range []struct {
		name   string
		mode   core.ResolutionMode
		target string
	}{
		{"dual", core.ResolutionModeESM, "/project/node_modules/dual/esm.d.mts"},
		{"dual", core.ResolutionModeCommonJS, "/project/node_modules/dual/cjs.d.cts"},
		{"./lib/db", core.ResolutionModeCommonJS, "/project/lib/db.ts"},
		{"alias", core.ResolutionModeESM, "/project/lib/db.ts"},
		{"reference", core.ResolutionModeCommonJS, "/project/reference/dist/index.d.ts"},
	} {
		resolved, trace, err := resolver.ResolveModuleName(test.name, "/project/main.mts", test.mode, nil)
		if err != nil || resolved == nil || resolved.ResolvedFileName.AsString() != test.target || len(trace) == 0 {
			t.Fatalf("native trace mismatch: %+v trace=%+v error=%v", resolved, trace, err)
		}
		t.Logf("native %s mode=%v -> %s (%d trace records)", test.name, test.mode, test.target, len(trace))
	}
	resolved, trace := resolver.ResolveTypeReferenceDirective("node", "/project/main.mts", core.ResolutionModeCommonJS, nil)
	if resolved == nil || resolved.ResolvedFileName != "/project/node_modules/@types/node/index.d.ts" || len(trace) == 0 {
		t.Fatalf("native type-reference trace mismatch: %+v trace=%+v", resolved, trace)
	}
	t.Logf("native types=node -> %s (%d trace records)", resolved.ResolvedFileName, len(trace))

}

func TestResolutionUnresolvedReferencesKeepLocalCallsAndIndependentFacts(t *testing.T) {
	program, host := semanticProgram(t, map[string]any{
		"/project/tsconfig.json": `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"]}`,
		"/project/main.ts": `/// <reference path="absent.ts" />
/// <reference types="absent" />
/// <reference lib="notalib" />
const require = unknown;
require('./known'); import('./known.js');`,
		"/project/known.ts": "export {};",
	}, "/project/tsconfig.json")
	result := semanticSites(t, program, host, "/project/main.ts")
	if len(result.Occurrences) != 5 {
		t.Fatalf("missing site: %+v", result)
	}
	for i := 0; i < 3; i++ {
		if !strings.HasPrefix(result.Occurrences[i].Gap, "unresolved") {
			t.Errorf("missing explicit reference gap: %+v", result.Occurrences[i])
		}
	}
	if result.Occurrences[3].Binding != "local" || result.Occurrences[3].Target != "" || result.Occurrences[4].Target != "/project/known.ts" {
		t.Fatalf("local require or known sibling: %+v", result)
	}
}

func TestResolutionRetainsSymlinkAndProjectRedirectEvidence(t *testing.T) {
	for _, redirect := range []bool{false, true} {
		t.Run(map[bool]string{false: "symlink", true: "project-redirect"}[redirect], func(t *testing.T) {
			config := `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"]}`
			if redirect {
				config = `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"],"references":[{"path":"./reference"}]}`
			}
			files := map[string]any{
				"/project/tsconfig.json":             config,
				"/project/main.ts":                   `import "reference";`,
				"/project/node_modules/reference":    vfstest.Symlink("/project/reference"),
				"/project/reference/tsconfig.json":   `{"compilerOptions":{"composite":true,"outDir":"dist"},"files":["index.ts"]}`,
				"/project/reference/package.json":    `{"name":"reference","version":"1.0.0","types":"dist/index.d.ts"}`,
				"/project/reference/index.ts":        "export {};",
				"/project/reference/dist/index.d.ts": "export {};",
			}
			program, host := semanticProgram(t, files, "/project/tsconfig.json")
			result := semanticSites(t, program, host, "/project/main.ts")
			site := result.Occurrences[0]
			if site.Target != "/project/reference/dist/index.d.ts" || site.OriginalPath != "/project/node_modules/reference/dist/index.d.ts" || site.Gap != "" {
				t.Fatalf("selected link or redirect evidence lost: %+v", site)
			}
		})
	}
}

func TestResolutionLibraryReplacementAndConditionalContexts(t *testing.T) {
	files := map[string]any{
		"/project/tsconfig.json":   `{"compilerOptions":{"module":"nodenext","libReplacement":true,"customConditions":["development"]},"files":["main.mts"]}`,
		"/project/production.json": `{"compilerOptions":{"module":"nodenext","libReplacement":true},"files":["main.mts"]}`,
		"/project/main.mts": `/// <reference lib="es2015.promise" />
import "dual";`,
		"/project/node_modules/@typescript/lib-es2015/package.json": `{"name":"@typescript/lib-es2015","exports":{"./promise":"./promise.d.ts"}}`,
		"/project/node_modules/@typescript/lib-es2015/promise.d.ts": "interface Promise<T> {}",
		"/project/node_modules/dual/package.json":                   `{"exports":{"development":"./dev.d.mts","default":"./prod.d.mts"}}`,
		"/project/node_modules/dual/dev.d.mts":                      "export {};", "/project/node_modules/dual/prod.d.mts": "export {};",
	}
	for _, config := range []string{"tsconfig.json", "production.json"} {
		t.Run(config, func(t *testing.T) {
			program, host := semanticProgram(t, files, "/project/"+config)
			result := semanticSites(t, program, host, "/project/main.mts")
			want := "/project/node_modules/dual/dev.d.mts"
			if config == "production.json" {
				want = "/project/node_modules/dual/prod.d.mts"
			}
			if result.Occurrences[0].Target != "/project/node_modules/@typescript/lib-es2015/promise.d.ts" || result.Occurrences[1].Target != want {
				t.Fatalf("replacement or context condition lost: %+v", result)
			}
		})
	}
}

type nativeTraceHost struct{ compiler.CompilerHost }

func (nativeTraceHost) GetCurrentDirectory() tspath.RootedDirectoryPath { return "/project" }

func TestResolutionUncertainScopeCannotHideIndependentTarget(t *testing.T) {
	program, host := semanticProgram(t, map[string]any{
		"/project/tsconfig.json": `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"]}`,
		"/project/main.ts":       `with (scope) { require('./known'); } import('./known.js');`,
		"/project/known.ts":      "export {};",
	}, "/project/tsconfig.json")
	result := semanticSites(t, program, host, "/project/main.ts")
	if result.Occurrences[0].Gap != "uncertain_binding" || result.Occurrences[0].Target != "" {
		t.Errorf("dynamic scope must stay uncertain: %+v", result.Occurrences[0])
	}
	if result.Occurrences[1].Target != "/project/known.ts" {
		t.Errorf("independent import lost: %+v", result.Occurrences[1])
	}
}

func TestResolutionEmitsNativePackageRedirectAliases(t *testing.T) {
	// Same native package identity at two physical instances deduplicates the
	// nested declaration to the first imported instance. The path-alias cases
	// above cannot produce or protect this separate redirect receipt.
	program, host := semanticProgram(t, map[string]any{
		"/project/tsconfig.json":                           `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"]}`,
		"/project/main.ts":                                 `import "shared"; import "./nested/use.js";`,
		"/project/nested/use.ts":                           `import "shared"; export {};`,
		"/project/node_modules/shared/package.json":        `{"name":"shared","version":"1.0.0","types":"index.d.ts"}`,
		"/project/node_modules/shared/index.d.ts":          "export interface Shared {}",
		"/project/nested/node_modules/shared/package.json": `{"name":"shared","version":"1.0.0","types":"index.d.ts"}`,
		"/project/nested/node_modules/shared/index.d.ts":   "export interface Shared {}",
	}, "/project/tsconfig.json")
	// Independently establish the native deduplication state before calling the
	// collector/resolution pass; no expectation comes from its emitted aliases.
	source := program.GetSourceFile("/project/node_modules/shared/index.d.ts")
	if source == nil {
		t.Fatal("native shared declaration was not included")
	}
	native := program.GetRedirectTargets(source.PathKey())
	const alias = "/project/nested/node_modules/shared/index.d.ts"
	if len(native) != 1 || native[0].AsString() != alias {
		t.Fatalf("native redirect setup expected %s, got %v", alias, native)
	}
	result := semanticSites(t, program, host, "/project/main.ts")
	if len(result.Occurrences) != 2 {
		t.Fatalf("unexpected source inventory: %+v", result)
	}
	aliases := result.Occurrences[0].Aliases
	if len(aliases) != 1 || aliases[0] != alias {
		t.Fatalf("emitted aliases expected [%s], got %v", alias, aliases)
	}
	// A site selecting the redirected instance must preserve that route too.
	nested := semanticSites(t, program, host, "/project/nested/use.ts").Occurrences[0]
	if len(nested.Aliases) != 1 || nested.Aliases[0] != alias {
		t.Fatalf("nested redirect aliases expected [%s], got %v", alias, nested.Aliases)
	}
}

func TestResolutionAmbientModuleIsNotPhysicalSelection(t *testing.T) {
	program, host := semanticProgram(t, map[string]any{
		"/project/tsconfig.json": `{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts","ambient.d.ts"]}`,
		"/project/main.ts":       `import "fs";`,
		"/project/ambient.d.ts":  `declare module "fs" { export interface Value {} }`,
	}, "/project/tsconfig.json")
	result := semanticSites(t, program, host, "/project/main.ts")
	if len(result.Occurrences) != 1 || result.Occurrences[0].Gap != "ambient_module" || result.Occurrences[0].Target != "" {
		t.Fatalf("ambient module is not an unresolved physical lookup: %+v", result.Occurrences)
	}
}
