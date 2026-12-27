package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"slices"
	"strings"

	"github.com/microsoft/TypeScript/tsc/internal/ast"
	nativejson "github.com/microsoft/TypeScript/tsc/internal/json"
	"github.com/microsoft/TypeScript/tsc/internal/tsoptions"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
	"github.com/microsoft/TypeScript/tsc/internal/vfs"
)

type configDescriptor struct {
	Config          string   `json:"config"`
	References      []string `json:"references"`
	OptionsDigest   string   `json:"options_digest"`
	CompilerVersion string   `json:"compiler_version"`
	Files           []string `json:"files"`
	Include         []string `json:"include"`
	Exclude         []string `json:"exclude"`
}

type configRoute struct {
	From string `json:"from"`
	To   string `json:"to"`
	Kind string `json:"kind"`
}

type configDiagnostic struct {
	Kind   string   `json:"kind"`
	Config string   `json:"config"`
	Route  []string `json:"route"`
	Code   int32    `json:"code"`
	File   string   `json:"file"`
	Start  int      `json:"start"`
	Length int      `json:"length"`
}

type configExpansion struct {
	Contexts    []configDescriptor  `json:"contexts"`
	Routes      []configRoute       `json:"routes"`
	Diagnostics []configDiagnostic  `json:"diagnostics"`
	Refusals    []map[string]string `json:"refusals"`
}

func expandConfigs(filesystem vfs.FS, configPath string) (configExpansion, error) {
	result := configExpansion{Contexts: []configDescriptor{}, Routes: []configRoute{}, Diagnostics: []configDiagnostic{}, Refusals: []map[string]string{}}
	if !virtualPath(configPath) {
		return result, fmt.Errorf("unapproved virtual config")
	}
	expansion := configDiscovery{fs: filesystem, result: &result, visited: map[tspath.PathKey]bool{}, active: map[tspath.PathKey]bool{}}
	result.Routes = append(result.Routes, configRoute{To: configPath, Kind: "root"})
	err := expansion.visit(tspath.RootedFilePathFromNormalized(configPath), nil)
	return result, err
}

// Keep the graph's ordered edges, rather than expanding every path through a
// diamond into a separate context. The journal retains physical route evidence.
type configDiscovery struct {
	fs      vfs.FS
	result  *configExpansion
	visited map[tspath.PathKey]bool
	active  map[tspath.PathKey]bool
}

func (d *configDiscovery) visit(name tspath.RootedFilePath, route []string) error {
	key := d.fs.CaseSensitivity().PathKey(name.AsPath())
	canonical := d.fs.Realpath(name.AsPath())
	canonicalKey := d.fs.CaseSensitivity().PathKey(canonical)
	route = append(route, name.AsString())
	if d.active[canonicalKey] {
		d.issue("reference_cycle", name.AsString(), route, name.AsString())
		return nil
	}
	if d.visited[key] {
		return nil
	}
	d.visited[key], d.active[canonicalKey] = true, true
	defer delete(d.active, canonicalKey)
	trace := &extendsTrace{result: d.result, from: name.AsString()}
	config, diagnostics := tsoptions.GetParsedCommandLineOfConfigFile(name, nil, nil, parseHost{d.fs}, trace)
	d.diagnostics(name.AsString(), route, diagnostics)
	if config == nil {
		return nil
	}
	d.diagnostics(name.AsString(), route, config.GetConfigFileParsingDiagnostics())
	effective := tsoptions.ConvertToTSConfig(config, name)
	digest, err := effectiveOptionsDigest(config)
	if err != nil {
		return err
	}
	descriptor := configDescriptor{
		Config: canonical.AsString(), References: []string{}, OptionsDigest: digest,
		CompilerVersion: compilerVersion(), Files: []string{},
		Include: slices.Clone(effective.Include), Exclude: slices.Clone(effective.Exclude),
	}
	if descriptor.Include == nil {
		descriptor.Include = []string{}
	}
	if descriptor.Exclude == nil {
		descriptor.Exclude = []string{}
	}
	for range config.CompilerOptions().Plugins {
		d.issue("required_plugin", name.AsString(), route, name.AsString())
	}
	for _, file := range config.FileNames() {
		if !d.fs.FileExists(file) {
			d.issue("missing_source", name.AsString(), route, file.AsString())
			continue
		}
		if strings.HasSuffix(file.AsString(), ".ts") || strings.HasSuffix(file.AsString(), ".tsx") || strings.HasSuffix(file.AsString(), ".mts") || strings.HasSuffix(file.AsString(), ".cts") {
			descriptor.Files = append(descriptor.Files, d.fs.Realpath(file.AsPath()).AsString())
		}
	}
	slices.Sort(descriptor.Files)
	descriptor.Files = slices.Compact(descriptor.Files)
	for _, reference := range config.ResolvedProjectReferencePaths() {
		descriptor.References = append(descriptor.References, d.fs.Realpath(reference.AsPath()).AsString())
	}
	d.result.Contexts = append(d.result.Contexts, descriptor)
	for _, reference := range config.ResolvedProjectReferencePaths() {
		d.result.Routes = append(d.result.Routes, configRoute{From: name.AsString(), To: reference.AsString(), Kind: "reference"})
		if err := d.visit(reference, route); err != nil {
			return err
		}
	}
	return nil
}

// This native callback observes include edges without caching compiler inputs.
// Re-enter the native parser so nested and repeated includes keep their origin.
type extendsTrace struct {
	result *configExpansion
	from   string
}

func (t *extendsTrace) GetExtendedConfig(name tspath.RootedFilePath, key tspath.PathKey, stack []tspath.PathKey, fs vfs.FS) *tsoptions.ExtendedConfigCacheEntry {
	t.result.Routes = append(t.result.Routes, configRoute{From: t.from, To: name.AsString(), Kind: "extends"})
	previous := t.from
	t.from = name.AsString()
	defer func() { t.from = previous }()
	return tsoptions.ParseExtendedConfig(name, key, stack, fs, t)
}

func (d *configDiscovery) issue(kind, config string, route []string, file string) {
	d.result.Diagnostics = append(d.result.Diagnostics, configDiagnostic{Kind: kind, Config: config, Route: slices.Clone(route), File: file})
}

func (d *configDiscovery) diagnostics(config string, route []string, diagnostics []*ast.Diagnostic) {
	for _, diagnostic := range diagnostics {
		file := config
		if diagnostic.File() != nil {
			file = diagnostic.File().FileName().AsString()
		}
		d.result.Diagnostics = append(d.result.Diagnostics, configDiagnostic{
			Kind: "compiler", Config: config, Route: slices.Clone(route), Code: diagnostic.Code(),
			File: file, Start: diagnostic.Pos(), Length: diagnostic.Len(),
		})
	}
}

// Native serialization normalizes enum names, inherited values and implied
// options. A fixed anchor preserves the meaning of relative path options across
// configs; standard JSON then sorts every object, including nested paths maps.
func effectiveOptionsDigest(config *tsoptions.ParsedCommandLine) (string, error) {
	options := tsoptions.ConvertToTSConfig(config, "/project/__archway_options__.json").CompilerOptions
	if config.CompilerOptions().Paths.Size() > 0 {
		options.Set("pathsBasePath", config.CompilerOptions().GetPathsBasePath(config.BaseDirectory()).AsString())
	}
	data, err := nativejson.Marshal(options)
	if err != nil {
		return "", err
	}
	var normalized any
	if err := json.Unmarshal(data, &normalized); err != nil {
		return "", err
	}
	data, err = json.Marshal(normalized)
	if err != nil {
		return "", err
	}
	hash := sha256.Sum256(data)
	return hex.EncodeToString(hash[:]), nil
}

func compilerConfig(s *session, configPath string) (any, error) {
	if !virtualPath(configPath) {
		return nil, fmt.Errorf("unapproved virtual config")
	}
	filesystem := &virtualFS{session: s}
	reply := filesystem.call("case_sensitive", "/project")
	if reply.Status != "ok" {
		return nil, fmt.Errorf("missing filesystem case rules")
	}
	filesystem.caseSensitivity = tspath.CaseInsensitive
	if reply.Value == true {
		filesystem.caseSensitivity = tspath.CaseSensitive
	}
	result, err := expandConfigs(filesystem, configPath)
	if filesystem.err != nil {
		return nil, filesystem.err
	}
	result.Refusals = append(result.Refusals, filesystem.refusals...)
	return result, err
}
