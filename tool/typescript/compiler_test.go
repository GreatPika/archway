package main

import (
	"context"
	"testing"

	"github.com/microsoft/TypeScript/tsc/internal/bundled"
	"github.com/microsoft/TypeScript/tsc/internal/compiler"
	"github.com/microsoft/TypeScript/tsc/internal/tsoptions"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
	"github.com/microsoft/TypeScript/tsc/internal/vfs/vfstest"
)

// The real compiler must resolve Promise from the bundled standard library,
// then reject an incorrect assignment without any OS filesystem in its host.
func TestCompilerUsesEmbeddedDefaultLibraries(t *testing.T) {
	for _, test := range []struct {
		name   string
		source string
		valid  bool
	}{
		{"valid", "const value: Promise<number> = Promise.resolve(42);", true},
		{"invalid", "const value: Promise<string> = Promise.resolve(42);", false},
	} {
		t.Run(test.name, func(t *testing.T) {
			fs := bundled.WrapFS(vfstest.FromMap(map[string]any{
				"/project/tsconfig.json": `{"compilerOptions":{"target":"es2022","strict":true,"noEmit":true},"files":["main.ts"]}`,
				"/project/main.ts":       test.source,
			}, tspath.CaseSensitive))
			config, diagnostics := tsoptions.GetParsedCommandLineOfConfigFile(
				"/project/tsconfig.json", nil, nil, tsoptions.NewDefaultParseConfigHost(fs), nil)
			if len(diagnostics) != 0 {
				t.Fatalf("config diagnostics: %v", diagnostics)
			}
			ctx := context.Background()
			host := compiler.NewCompilerHost(fs, bundled.LibPath(), nil, nil, nil)
			program, err := compiler.NewProgram(ctx, compiler.ProgramOptions{Config: config, Host: host})
			if err != nil {
				t.Fatal(err)
			}
			libraryFound := false
			for _, source := range program.SourceFiles() {
				if source.FileName() == bundled.LibPath().ResolveFile("lib.es2015.promise.d.ts") {
					libraryFound = true
				}
			}
			if !libraryFound {
				t.Fatal("compiler did not load the embedded Promise library")
			}
			actual := program.GetSemanticDiagnostics(ctx, nil)
			if (len(actual) == 0) != test.valid {
				t.Fatalf("valid=%v, semantic diagnostics=%v", test.valid, actual)
			}
			if !test.valid && (len(actual) != 1 || actual[0].Code() != 2322) {
				t.Fatalf("expected assignment diagnostic 2322, got %v", actual)
			}
		})
	}
}
