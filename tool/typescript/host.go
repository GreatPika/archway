package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io/fs"
	"path"
	"strings"
	"sync"
	"time"

	"github.com/microsoft/TypeScript/tsc/internal/bundled"
	"github.com/microsoft/TypeScript/tsc/internal/compiler"
	"github.com/microsoft/TypeScript/tsc/internal/tsoptions"
	"github.com/microsoft/TypeScript/tsc/internal/tspath"
	"github.com/microsoft/TypeScript/tsc/internal/vfs"
)

// Both compiler hosts share this filesystem. Only bundled.WrapFS may bypass it.
// The compiler can call FS from concurrent workers; the lock serializes the
// complete request/reply, never allowing two outstanding host requests.
type virtualFS struct {
	session         *session
	mutex           sync.Mutex
	err             error
	caseSensitivity tspath.CaseSensitivity
	refusals        []map[string]string
}

type hostReply struct {
	Status  string      `json:"status"`
	Content *string     `json:"content,omitempty"`
	Value   any         `json:"value,omitempty"`
	Path    string      `json:"path,omitempty"`
	Target  string      `json:"target,omitempty"`
	Entries []hostEntry `json:"entries,omitempty"`
}
type hostEntry struct {
	Name string `json:"name"`
	Kind string `json:"kind"`
	Link bool   `json:"link"`
}

func virtualPath(name string) bool {
	return (name == "/project" || strings.HasPrefix(name, "/project/")) &&
		path.Clean(name) == name && !strings.ContainsAny(name, "\\:\x00")
}

func (v *virtualFS) call(operation, name string) hostReply {
	v.mutex.Lock()
	defer v.mutex.Unlock()
	var reply hostReply
	if v.err != nil {
		return reply
	}
	// The repository is the virtual filesystem root. TypeScript's implicit
	// ancestor type search has no parent node_modules tree in that namespace.
	// This fixed absence is not an attempted physical read or a project escape.
	if operation == "directory_exists" && (name == "/" || name == "/node_modules") {
		return hostReply{Status: "absent"}
	}
	if !virtualPath(name) {
		if len(v.refusals) == 200000 {
			v.err = fmt.Errorf("compiler probe limit")
			return reply
		}
		v.refusals = append(v.refusals, map[string]string{"operation": operation, "path": "<outside virtual root>"})
		return hostReply{Status: "refused"}
	}
	if v.session.hostRequests == 200000 {
		v.err = fmt.Errorf("compiler probe limit")
		return reply
	}
	v.session.hostRequests++
	if err := v.session.write("host_request", map[string]string{"operation": operation, "path": name}); err != nil {
		v.err = err
		return reply
	}
	frame, err := v.session.readHostReply()
	if err == nil {
		err = decode(frame.Payload, &reply)
	}
	if err == nil {
		err = validateHostReply(operation, frame.Payload, reply)
	}
	if err != nil {
		v.err = err
		return hostReply{}
	}
	return reply
}

func validateHostReply(operation string, raw []byte, reply hostReply) error {
	var fields map[string]json.RawMessage
	if err := json.Unmarshal(raw, &fields); err != nil {
		return err
	}
	if reply.Status == "absent" || reply.Status == "refused" {
		if len(fields) == 1 {
			return nil
		}
		return fmt.Errorf("unexpected host reply fields")
	}
	if reply.Status != "ok" || len(fields) != 2 {
		return fmt.Errorf("invalid host reply shape")
	}
	field := "value"
	valid := false
	switch operation {
	case "file_exists", "directory_exists", "case_sensitive":
		_, valid = reply.Value.(bool)
	case "kind":
		valid = reply.Value == "file" || reply.Value == "directory"
	case "read_file":
		field = "content"
		valid = reply.Content != nil && len(*reply.Content) <= 4*1024*1024
	case "realpath":
		field = "path"
		valid = virtualPath(reply.Path)
	case "read_link":
		field = "target"
		valid = reply.Target != ""
	case "read_directory":
		field = "entries"
		var entries []map[string]any
		if err := json.Unmarshal(fields[field], &entries); err != nil {
			return err
		}
		valid = entries != nil
		names := map[string]bool{}
		for _, entry := range entries {
			name, named := entry["name"].(string)
			kind, typed := entry["kind"].(string)
			_, linked := entry["link"].(bool)
			if len(entry) != 3 || !named || !typed || !linked || name == "" || name == "." || name == ".." || strings.ContainsAny(name, "/\\\x00") || names[name] || (kind != "file" && kind != "directory") {
				valid = false
				break
			}
			names[name] = true
		}
	}
	if !valid || fields[field] == nil || bytes.Equal(fields[field], []byte("null")) {
		return fmt.Errorf("invalid host reply value")
	}
	return nil
}

func (v *virtualFS) CaseSensitivity() tspath.CaseSensitivity { return v.caseSensitivity }
func (v *virtualFS) FileExists(name tspath.RootedFilePath) bool {
	r := v.call("file_exists", name.AsString())
	return r.Status == "ok" && r.Value == true
}
func (v *virtualFS) DirectoryExists(name tspath.RootedDirectoryPath) bool {
	r := v.call("directory_exists", name.AsString())
	return r.Status == "ok" && r.Value == true
}
func (v *virtualFS) ReadFile(name tspath.RootedFilePath) (string, bool) {
	r := v.call("read_file", name.AsString())
	if r.Status != "ok" || r.Content == nil {
		return "", false
	}
	return *r.Content, true
}
func (v *virtualFS) Realpath(name tspath.RootedPath) tspath.RootedPath {
	r := v.call("realpath", name.AsString())
	if r.Status != "ok" || !virtualPath(r.Path) {
		return name
	}
	return tspath.RootedPathFromNormalized(r.Path)
}
func (v *virtualFS) GetAccessibleEntries(name tspath.RootedDirectoryPath) vfs.Entries {
	r := v.call("read_directory", name.AsString())
	entries := vfs.Entries{Symlinks: map[string]struct{}{}}
	if r.Status != "ok" {
		return entries
	}
	for _, entry := range r.Entries {
		if entry.Name == "" || entry.Name == "." || entry.Name == ".." || strings.ContainsAny(entry.Name, "/\\\x00") {
			v.mutex.Lock()
			v.err = fmt.Errorf("invalid directory entry")
			v.mutex.Unlock()
			return vfs.Entries{}
		}
		switch entry.Kind {
		case "file":
			entries.Files = append(entries.Files, entry.Name)
		case "directory":
			entries.Directories = append(entries.Directories, entry.Name)
		default:
			continue
		}
		if entry.Link {
			entries.Symlinks[entry.Name] = struct{}{}
		}
	}
	return entries
}
func (v *virtualFS) Stat(name tspath.RootedPath) vfs.FileInfo {
	r := v.call("kind", name.AsString())
	if r.Status != "ok" {
		return nil
	}
	if r.Value != "file" && r.Value != "directory" {
		return nil
	}
	return virtualInfo{name: path.Base(name.AsString()), directory: r.Value == "directory"}
}
func (*virtualFS) WriteFile(tspath.RootedFilePath, string) error         { return fs.ErrPermission }
func (*virtualFS) AppendFile(tspath.RootedFilePath, string) error        { return fs.ErrPermission }
func (*virtualFS) Remove(tspath.RootedPath) error                        { return fs.ErrPermission }
func (*virtualFS) Chtimes(tspath.RootedPath, time.Time, time.Time) error { return fs.ErrPermission }

type virtualInfo struct {
	name      string
	directory bool
}

func (i virtualInfo) Name() string { return i.name }
func (virtualInfo) Size() int64    { return 0 }
func (i virtualInfo) Mode() fs.FileMode {
	if i.directory {
		return fs.ModeDir | 0555
	}
	return 0444
}
func (virtualInfo) ModTime() time.Time { return time.Time{} }
func (i virtualInfo) IsDir() bool      { return i.directory }
func (virtualInfo) Sys() any           { return nil }

// Deny content mapper packages during config parsing, before the compiler can
// acquire a mapper. Program hosts additionally have no mapper project to run.
type parseHost struct{ fs vfs.FS }

func (h parseHost) FS() vfs.FS                                                  { return h.fs }
func (parseHost) IsContentMapperPackageAllowed(tspath.RootedDirectoryPath) bool { return false }

func compilerProgram(s *session, configPath, sourcePath string, resolve bool) (any, error) {
	if !virtualPath(configPath) {
		return nil, fmt.Errorf("unapproved virtual config")
	}
	v := &virtualFS{session: s}
	caseReply := v.call("case_sensitive", "/project")
	if caseReply.Status != "ok" {
		return nil, fmt.Errorf("missing filesystem case rules")
	}
	caseSensitive, ok := caseReply.Value.(bool)
	if !ok {
		return nil, fmt.Errorf("invalid filesystem case rules")
	}
	v.caseSensitivity = tspath.CaseInsensitive
	if caseSensitive {
		v.caseSensitivity = tspath.CaseSensitive
	}
	filesystem := bundled.WrapFS(v)
	config, diagnostics := tsoptions.GetParsedCommandLineOfConfigFile(tspath.RootedFilePathFromNormalized(configPath), nil, nil, parseHost{filesystem}, nil)
	codes := make([]int32, 0, len(diagnostics))
	for _, diagnostic := range diagnostics {
		codes = append(codes, diagnostic.Code())
	}
	files := []string{}
	embedded := 0
	if config != nil {
		for _, diagnostic := range config.GetConfigFileParsingDiagnostics() {
			codes = append(codes, diagnostic.Code())
		}
		ctx := context.Background()
		host := compiler.NewCompilerHost(filesystem, bundled.LibPath(), nil, nil, nil)
		program, err := compiler.NewProgram(ctx, compiler.ProgramOptions{Config: config, Host: host})
		if err != nil {
			return nil, err
		}
		if sourcePath != "" {
			source := program.GetSourceFile(tspath.RootedFilePathFromNormalized(sourcePath))
			if source == nil {
				return nil, fmt.Errorf("source outside compiler context")
			}
			program.GetBindDiagnostics(ctx, source)
			result, err := enumerateOccurrences(source, &s.positions)
			if err == nil && resolve {
				result, err = resolveOccurrences(ctx, program, host, source, result)
			}
			result.Refusals = v.refusals
			if v.err != nil {
				return nil, v.err
			}
			return result, err
		}
		for _, source := range program.SourceFiles() {
			name := source.FileName().AsString()
			if strings.HasPrefix(name, bundled.LibPath().AsString()+"/") {
				embedded++
			} else {
				files = append(files, name)
			}
		}
		for _, diagnostic := range program.GetSemanticDiagnostics(ctx, nil) {
			codes = append(codes, diagnostic.Code())
		}
	}
	if v.err != nil {
		return nil, v.err
	}
	if sourcePath != "" {
		return nil, fmt.Errorf("missing compiler context")
	}
	return map[string]any{"files": files, "diagnostics": codes, "embedded_libraries": embedded, "refusals": v.refusals}, nil
}
