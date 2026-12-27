package main

import (
	"reflect"
	"strings"
	"testing"

	"github.com/microsoft/TypeScript/tsc/internal/tspath"
	"github.com/microsoft/TypeScript/tsc/internal/vfs"
	"github.com/microsoft/TypeScript/tsc/internal/vfs/vfstest"
)

type configReads struct {
	vfs.FS
	reads []string
}

func (f *configReads) ReadFile(name tspath.RootedFilePath) (string, bool) {
	f.reads = append(f.reads, name.AsString())
	return f.FS.ReadFile(name)
}

func TestConfigReferenceClosurePreservesContextsAndOrder(t *testing.T) {
	files := map[string]any{
		"/project/tsconfig.json":   `{"files":[],"references":[{"path":"./b"},{"path":"./a"}]}`,
		"/project/base.json":       `{"compilerOptions":{"strict":true},"include":["src/**/*.ts"],"exclude":["src/excluded.ts"]}`,
		"/project/a/tsconfig.json": `{"extends":"../base.json","compilerOptions":{"module":"nodenext"},"files":["../shared.ts"]}`,
		"/project/b/tsconfig.json": `{"extends":"../base.json","compilerOptions":{"module":"preserve"},"files":["../shared.ts"]}`,
		"/project/shared.ts":       `import "missing-package";`,
		"/project/src/a.ts":        "export {};",
		"/project/src/excluded.ts": "export {};",
	}
	fs := &configReads{FS: vfstest.FromMap(files, tspath.CaseSensitive)}
	result, err := expandConfigs(fs, "/project/tsconfig.json")
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Contexts) != 3 {
		t.Fatalf("expected solution and two distinct contexts, got %+v", result)
	}
	for i, expected := range []string{"/project/tsconfig.json", "/project/b/tsconfig.json", "/project/a/tsconfig.json"} {
		if result.Contexts[i].Config != expected {
			t.Fatalf("context %d expected %s, got %+v", i, expected, result.Contexts[i])
		}
	}
	if !reflect.DeepEqual(result.Contexts[0].References, []string{"/project/b/tsconfig.json", "/project/a/tsconfig.json"}) {
		t.Fatalf("reference order lost: %+v", result.Contexts[0])
	}
	if len(result.Contexts[0].Files) != 0 {
		t.Fatalf("empty solution acquired files: %+v", result.Contexts[0])
	}
	for _, context := range result.Contexts[1:] {
		if !reflect.DeepEqual(context.Files, []string{"/project/shared.ts", "/project/src/a.ts"}) {
			t.Fatalf("wrong positive membership or exclusion: %+v", context)
		}
		if !reflect.DeepEqual(context.Exclude, []string{"../src/excluded.ts"}) {
			t.Fatalf("effective exclusion lost: %+v", context)
		}
		if context.CompilerVersion != "7.1.2" || len(context.OptionsDigest) != 64 {
			t.Fatalf("incomplete descriptor: %+v", context)
		}
	}
	if result.Contexts[1].OptionsDigest == result.Contexts[2].OptionsDigest {
		t.Fatal("different effective contexts merged")
	}
	expectedRoutes := []configRoute{
		{From: "", To: "/project/tsconfig.json", Kind: "root"},
		{From: "/project/tsconfig.json", To: "/project/b/tsconfig.json", Kind: "reference"},
		{From: "/project/b/tsconfig.json", To: "/project/base.json", Kind: "extends"},
		{From: "/project/tsconfig.json", To: "/project/a/tsconfig.json", Kind: "reference"},
		{From: "/project/a/tsconfig.json", To: "/project/base.json", Kind: "extends"},
	}
	if !reflect.DeepEqual(result.Routes, expectedRoutes) {
		t.Fatalf("expected original ordered include routes %+v, got %+v", expectedRoutes, result.Routes)
	}
	if len(result.Diagnostics) != 0 {
		t.Fatalf("unexpected diagnostics: %+v", result.Diagnostics)
	}
	for _, read := range fs.reads {
		if !strings.HasSuffix(read, ".json") {
			t.Fatalf("admission read source or started operand work: %s", read)
		}
	}
}

func TestConfigOptionsDigestUsesNormalizedEffectiveOptions(t *testing.T) {
	for _, test := range []struct {
		name, left, right string
		equal             bool
	}{
		{"reordered", `{"strict":true,"module":"nodenext","paths":{"b":["./b"],"a":["./a"]}}`, `{"paths":{"a":["./a"],"b":["./b"]},"module":"NodeNext","strict":true}`, true},
		{"changed", `{"strict":true}`, `{"strict":false}`, false},
	} {
		t.Run(test.name, func(t *testing.T) {
			fs := vfstest.FromMap(map[string]any{"/project/tsconfig.json": `{"compilerOptions":` + test.left + `,"files":[]}`}, tspath.CaseSensitive)
			left, err := expandConfigs(fs, "/project/tsconfig.json")
			if err != nil {
				t.Fatal(err)
			}
			fs = vfstest.FromMap(map[string]any{"/project/tsconfig.json": `{"compilerOptions":` + test.right + `,"files":[]}`}, tspath.CaseSensitive)
			right, err := expandConfigs(fs, "/project/tsconfig.json")
			if err != nil {
				t.Fatal(err)
			}
			if len(left.Contexts) != 1 || len(right.Contexts) != 1 {
				t.Fatalf("expected effective descriptors, got %+v / %+v", left, right)
			}
			if (left.Contexts[0].OptionsDigest == right.Contexts[0].OptionsDigest) != test.equal {
				t.Fatalf("normalized digest equality expected %v: %+v / %+v", test.equal, left, right)
			}
		})
	}
}

func TestConfigDigestIncludesInheritedPathOrigin(t *testing.T) {
	digests := []string{}
	for _, base := range []string{"a", "b"} {
		result, err := expandConfigs(vfstest.FromMap(map[string]any{
			"/project/tsconfig.json":          `{"extends":"./` + base + `/base.json","files":[]}`,
			"/project/" + base + "/base.json": `{"compilerOptions":{"paths":{"alias":["./src/*"]}}}`,
		}, tspath.CaseSensitive), "/project/tsconfig.json")
		if err != nil {
			t.Fatal(err)
		}
		if len(result.Contexts) != 1 {
			t.Fatalf("expected effective descriptor, got %+v", result)
		}
		digests = append(digests, result.Contexts[0].OptionsDigest)
	}
	if digests[0] == digests[1] {
		t.Fatalf("different inherited path origins merged: %v", digests)
	}
}

func TestConfigNestedExtendsRetainsEveryOrderedEdge(t *testing.T) {
	result, err := expandConfigs(vfstest.FromMap(map[string]any{
		"/project/tsconfig.json": `{"extends":["./first.json","./second.json"],"files":[]}`,
		"/project/first.json":    `{"extends":"./shared.json"}`,
		"/project/second.json":   `{"extends":"./shared.json"}`,
		"/project/shared.json":   `{"compilerOptions":{"strict":true}}`,
	}, tspath.CaseSensitive), "/project/tsconfig.json")
	if err != nil {
		t.Fatal(err)
	}
	expected := []configRoute{
		{To: "/project/tsconfig.json", Kind: "root"},
		{From: "/project/tsconfig.json", To: "/project/first.json", Kind: "extends"},
		{From: "/project/first.json", To: "/project/shared.json", Kind: "extends"},
		{From: "/project/tsconfig.json", To: "/project/second.json", Kind: "extends"},
		{From: "/project/second.json", To: "/project/shared.json", Kind: "extends"},
	}
	if !reflect.DeepEqual(result.Routes, expected) {
		t.Fatalf("expected original edges %+v, got %+v", expected, result.Routes)
	}
}

func TestConfigFailuresRetainOriginalRoutesAndIndependentMembership(t *testing.T) {
	for _, test := range []struct {
		name, config, kind string
		extra              map[string]any
	}{
		{"missing-source", `{"files":["present.ts","missing.ts"]}`, "missing_source", nil},
		{"unsupported-option", `{"compilerOptions":{"unknownArchwayOption":true},"files":["present.ts"]}`, "compiler", nil},
		{"plugin", `{"compilerOptions":{"plugins":[{"name":"untrusted-plugin"}]},"files":["present.ts"]}`, "required_plugin", nil},
		{"missing-extends", `{"extends":"./missing.json","files":["present.ts"]}`, "compiler", nil},
		{"extends-cycle", `{"extends":"./base.json","files":["present.ts"]}`, "compiler", map[string]any{"/project/base.json": `{"extends":"./child.json"}`}},
		{"repeated-extends-cycle", `{"extends":["./base.json","./base.json"],"files":["present.ts"]}`, "compiler", map[string]any{"/project/base.json": `{"extends":"./child.json"}`}},
		{"reference-cycle", `{"files":["present.ts"],"references":[{"path":"./tsconfig.json"}]}`, "reference_cycle", nil},
		{"missing-reference", `{"files":["present.ts"],"references":[{"path":"./missing"}]}`, "compiler", nil},
	} {
		t.Run(test.name, func(t *testing.T) {
			files := map[string]any{
				"/project/tsconfig.json": `{"files":[],"references":[{"path":"./child.json"}]}`,
				"/project/child.json":    test.config,
				"/project/present.ts":    "export {};",
			}
			for name, content := range test.extra {
				files[name] = content
			}
			result, err := expandConfigs(vfstest.FromMap(files, tspath.CaseSensitive), "/project/tsconfig.json")
			if err != nil {
				t.Fatal(err)
			}
			if len(result.Contexts) < 2 || !reflect.DeepEqual(result.Contexts[1].Files, []string{"/project/present.ts"}) {
				t.Errorf("valid membership lost alongside failure: %+v", result)
			}
			found := false
			for _, diagnostic := range result.Diagnostics {
				if diagnostic.Kind == test.kind && len(diagnostic.Route) >= 2 && diagnostic.Route[0] == "/project/tsconfig.json" && diagnostic.Route[1] == "/project/child.json" {
					found = true
					if strings.Contains(test.name, "extends-cycle") {
						expected := []string{"/project/tsconfig.json", "/project/child.json", "/project/base.json", "/project/child.json"}
						if diagnostic.Code != 18000 || !reflect.DeepEqual(diagnostic.Route, expected) {
							t.Errorf("expected native cycle 18000 with full route %v, got %+v", expected, diagnostic)
						}
					}
				}
			}
			if strings.Contains(test.name, "extends-cycle") {
				expected := []configRoute{
					{To: "/project/tsconfig.json", Kind: "root"},
					{From: "/project/tsconfig.json", To: "/project/child.json", Kind: "reference"},
					{From: "/project/child.json", To: "/project/base.json", Kind: "extends"},
					{From: "/project/base.json", To: "/project/child.json", Kind: "extends"},
				}
				if test.name == "repeated-extends-cycle" {
					expected = append(expected,
						configRoute{From: "/project/child.json", To: "/project/base.json", Kind: "extends"},
						configRoute{From: "/project/base.json", To: "/project/child.json", Kind: "extends"})
				}
				if !reflect.DeepEqual(result.Routes, expected) {
					t.Errorf("expected every ordered cycle edge %+v, got %+v", expected, result.Routes)
				}
			}
			if !found {
				t.Fatalf("expected %s with original include route, got %+v", test.kind, result.Diagnostics)
			}
		})
	}
}
