// Archway's private compiler peer is built inside the pinned TypeScript module.
package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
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

func exchange(input io.Reader, output io.Writer) error {
	var size uint32
	if err := binary.Read(input, binary.BigEndian, &size); err != nil {
		return err
	}
	if size == 0 || size > 8*1024*1024 {
		return fmt.Errorf("invalid frame length")
	}
	data := make([]byte, size)
	if _, err := io.ReadFull(input, data); err != nil {
		return err
	}
	var request struct {
		Kind string `json:"kind"`
		Name string `json:"name"`
	}
	decoder := json.NewDecoder(bytes.NewReader(data))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&request); err != nil {
		return err
	}
	var result any
	switch request.Kind {
	case "identity":
		if request.Name != "" {
			return fmt.Errorf("unexpected library name")
		}
		libraries := make(map[string]string, len(bundled.LibNames))
		for _, name := range bundled.LibNames {
			content, err := libraryContent(name)
			if err != nil {
				return err
			}
			hash := sha256.Sum256([]byte(content))
			libraries[name] = hex.EncodeToString(hash[:])
		}
		result = map[string]any{"compiler_version": core.Version(),
			"revision": compilerRevision, "protocol": protocolVersion,
			"target":     runtime.GOOS + "-" + runtime.GOARCH,
			"go_version": runtime.Version(), "libraries": libraries}
	case "library":
		if !slices.Contains(bundled.LibNames, request.Name) {
			return fmt.Errorf("unknown embedded library")
		}
		content, err := libraryContent(request.Name)
		if err != nil {
			return err
		}
		result = map[string]string{"content": content}
	default:
		return fmt.Errorf("unknown request kind")
	}
	response, err := json.Marshal(result)
	if err != nil {
		return err
	}
	if err := binary.Write(output, binary.BigEndian, uint32(len(response))); err != nil {
		return err
	}
	_, err = output.Write(response)
	return err
}

func main() {
	if err := exchange(os.Stdin, os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
