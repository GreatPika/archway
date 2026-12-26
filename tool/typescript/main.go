// Archway's private compiler peer is built inside the pinned TypeScript module.
package main

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"runtime"
	"slices"

	"github.com/microsoft/TypeScript/tsc/internal/bundled"
	"github.com/microsoft/TypeScript/tsc/internal/core"
)

func libraryContent(name string) (string, error) {
	if !bundled.Embedded {
		return "", fmt.Errorf("embedded libraries are required")
	}
	// A nil underlying filesystem makes any accidental physical fallback fail.
	content, ok := bundled.WrapFS(nil).ReadFile(bundled.LibPath().ResolveFile(name))
	if !ok {
		return "", fmt.Errorf("missing embedded library")
	}
	return content, nil
}

func compilerVersion() string { return core.Version() }

func compilerResult(operation string, name string) (any, error) {
	var result any
	switch operation {
	case "identity":
		if name != "" {
			return nil, fmt.Errorf("unexpected library name")
		}
		libraries := make(map[string]string, len(bundled.LibNames))
		for _, name := range bundled.LibNames {
			content, err := libraryContent(name)
			if err != nil {
				return nil, err
			}
			hash := sha256.Sum256([]byte(content))
			libraries[name] = hex.EncodeToString(hash[:])
		}
		result = map[string]any{"compiler_version": core.Version(),
			"revision": compilerRevision, "protocol": protocolVersion,
			"target":     runtime.GOOS + "-" + runtime.GOARCH,
			"go_version": runtime.Version(), "libraries": libraries}
	case "library":
		if !slices.Contains(bundled.LibNames, name) {
			return nil, fmt.Errorf("unknown embedded library")
		}
		content, err := libraryContent(name)
		if err != nil {
			return nil, err
		}
		result = map[string]string{"content": content}
	default:
		return nil, fmt.Errorf("unknown request kind")
	}
	return result, nil
}

func main() {
	if err := exchange(os.Stdin, os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
