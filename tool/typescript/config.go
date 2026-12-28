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

// Canonical memberships identify issued cells; the compiler still needs each
// original root spelling to preserve relative resolution and native binding.
// Retain their association during the existing membership walk, without I/O.
type parsedConfig struct {
	options *tsoptions.ParsedCommandLine
	roots   map[string][]tspath.RootedFilePath
}

func expandConfigs(filesystem vfs.FS, configPath string) (configExpansion, error) {
	return discoverConfigs(filesystem, configPath, nil)
}

func discoverConfigs(filesystem vfs.FS, configPath string, parsed map[string]*parsedConfig) (configExpansion, error) {
	result := configExpansion{Contexts: []configDescriptor{}, Routes: []configRoute{}, Diagnostics: []configDiagnostic{}, Refusals: []map[string]string{}}
	if !virtualPath(configPath) {
		return result, fmt.Errorf("unapproved virtual config")
	}
	expansion := configDiscovery{fs: filesystem, result: &result, visited: map[tspath.PathKey]bool{}, active: map[tspath.PathKey]bool{}, parsed: parsed}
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
	parsed  map[string]*parsedConfig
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
	trace := &extendsTrace{FS: d.fs, prefix: route,
		frames: []configReadFrame{{name: name, key: key}}, active: map[tspath.PathKey]int{key: 0},
		cycles: map[string][]*configCycle{}}
	config, diagnostics := tsoptions.GetParsedCommandLineOfConfigFile(name, nil, nil, parseHost{trace}, trace)
	d.diagnostics(name.AsString(), route, diagnostics, trace)
	if config == nil {
		return nil
	}
	var reconstructed *parsedConfig
	if d.parsed != nil {
		reconstructed = &parsedConfig{options: config, roots: map[string][]tspath.RootedFilePath{}}
		d.parsed[canonical.AsString()] = reconstructed
	}
	d.diagnostics(name.AsString(), route, config.GetConfigFileParsingDiagnostics(), trace)
	for _, event := range trace.events {
		if event.cycle == nil || event.cycle.confirmed {
			d.result.Routes = append(d.result.Routes, event.edge)
		}
	}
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
			canonicalSource := d.fs.Realpath(file.AsPath()).AsString()
			descriptor.Files = append(descriptor.Files, canonicalSource)
			if reconstructed != nil {
				reconstructed.roots[canonicalSource] = append(reconstructed.roots[canonicalSource], file)
			}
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

// Native parsing bypasses the extended-config callback when closing a cycle.
// Observe that read on the same FS, but publish it only when the native cycle
// diagnostic confirms its exact chain. No diagnostic message is split or parsed.
type extendsTrace struct {
	vfs.FS
	prefix []string
	frames []configReadFrame
	// Push/pop keeps this index aligned with frames for constant-time read lookup.
	active map[tspath.PathKey]int
	cycles map[string][]*configCycle
	events []configIncludeEvent
}

type configReadFrame struct {
	name tspath.RootedFilePath
	key  tspath.PathKey
	read bool
}

type configCycle struct {
	route     []string
	confirmed bool
}

type configIncludeEvent struct {
	edge  configRoute
	cycle *configCycle
}

func (t *extendsTrace) ReadFile(name tspath.RootedFilePath) (string, bool) {
	key := t.FS.CaseSensitivity().PathKey(name.AsPath())
	if index, active := t.active[key]; active {
		if index == len(t.frames)-1 && !t.frames[index].read {
			t.frames[index].read = true
		} else {
			keys := make([]string, 0, len(t.frames)-index+1)
			for _, frame := range t.frames[index:] {
				keys = append(keys, frame.key.AsString())
			}
			keys = append(keys, key.AsString())
			cycle := &configCycle{route: slices.Clone(t.prefix)}
			for _, frame := range t.frames[1:] {
				cycle.route = append(cycle.route, frame.name.AsString())
			}
			cycle.route = append(cycle.route, name.AsString())
			chain := strings.Join(keys, " -> ")
			t.cycles[chain] = append(t.cycles[chain], cycle)
			t.events = append(t.events, configIncludeEvent{edge: configRoute{From: t.frames[len(t.frames)-1].name.AsString(), To: name.AsString(), Kind: "extends"}, cycle: cycle})
		}
	}
	return t.FS.ReadFile(name)
}

func (t *extendsTrace) GetExtendedConfig(name tspath.RootedFilePath, key tspath.PathKey, stack []tspath.PathKey, fs vfs.FS) *tsoptions.ExtendedConfigCacheEntry {
	t.events = append(t.events, configIncludeEvent{edge: configRoute{From: t.frames[len(t.frames)-1].name.AsString(), To: name.AsString(), Kind: "extends"}})
	t.active[key] = len(t.frames)
	t.frames = append(t.frames, configReadFrame{name: name, key: key})
	defer func() { delete(t.active, key); t.frames = t.frames[:len(t.frames)-1] }()
	return tsoptions.ParseExtendedConfig(name, key, stack, fs, t)
}

func (d *configDiscovery) issue(kind, config string, route []string, file string) {
	d.result.Diagnostics = append(d.result.Diagnostics, configDiagnostic{Kind: kind, Config: config, Route: slices.Clone(route), File: file})
}

func (d *configDiscovery) diagnostics(config string, route []string, diagnostics []*ast.Diagnostic, trace *extendsTrace) {
	for _, diagnostic := range diagnostics {
		file := config
		if diagnostic.File() != nil {
			file = diagnostic.File().FileName().AsString()
		}
		includeRoute := route
		// 18000 is the pinned parser's circular-configuration diagnostic.
		if diagnostic.Code() == 18000 && len(diagnostic.MessageArgs()) == 1 {
			chain := diagnostic.MessageArgs()[0]
			if cycles := trace.cycles[chain]; len(cycles) > 0 {
				cycle := cycles[0]
				trace.cycles[chain] = cycles[1:]
				cycle.confirmed = true
				includeRoute = cycle.route
			}
		}
		d.result.Diagnostics = append(d.result.Diagnostics, configDiagnostic{
			Kind: "compiler", Config: config, Route: slices.Clone(includeRoute), Code: diagnostic.Code(),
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
	filesystem, err := compilerFilesystem(s)
	if err != nil {
		return nil, err
	}
	result, err := expandConfigs(filesystem, configPath)
	if filesystem.err != nil {
		return nil, filesystem.err
	}
	result.Refusals = append(result.Refusals, filesystem.refusals...)
	return result, err
}

func compilerFilesystem(s *session) (*virtualFS, error) {
	filesystem := &virtualFS{session: s}
	reply := filesystem.call("case_sensitive", "/project")
	if reply.Status != "ok" {
		return nil, fmt.Errorf("missing filesystem case rules")
	}
	filesystem.caseSensitivity = tspath.CaseInsensitive
	if reply.Value == true {
		filesystem.caseSensitivity = tspath.CaseSensitive
	}
	return filesystem, filesystem.err
}
