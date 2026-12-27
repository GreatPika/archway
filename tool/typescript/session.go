package main

import (
	"bytes"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"io"
	"reflect"
	"runtime"
)

const frameLimit = 8 * 1024 * 1024
const inputLimit = 256 * 1024 * 1024
const outputLimit = 128 * 1024 * 1024

type envelope struct {
	Protocol   int             `json:"protocol"`
	Compiler   string          `json:"compiler"`
	Target     string          `json:"target"`
	Invocation string          `json:"invocation"`
	Project    string          `json:"project"`
	Phase      string          `json:"phase"`
	Context    *string         `json:"context"`
	Source     *string         `json:"source"`
	Sequence   *int            `json:"sequence"`
	Kind       string          `json:"kind"`
	Payload    json.RawMessage `json:"payload"`
}

type session struct {
	input                       io.Reader
	output                      io.Writer
	identity                    envelope
	readSequence, writeSequence int
	inputBytes, outputBytes     int
	hostRequests, positions     int
}

func decode(data []byte, value any) error {
	decoder := json.NewDecoder(bytes.NewReader(data))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(value); err != nil {
		return err
	}
	if err := decoder.Decode(new(any)); err != io.EOF {
		return fmt.Errorf("trailing JSON data")
	}
	return nil
}

func (s *session) read(kind string) (envelope, error) {
	var value envelope
	var size uint32
	if err := binary.Read(s.input, binary.BigEndian, &size); err != nil {
		return value, err
	}
	if size == 0 || size > frameLimit || int(size)+4 > inputLimit-s.inputBytes {
		return value, fmt.Errorf("compiler input limit")
	}
	s.inputBytes += int(size) + 4
	data := make([]byte, size)
	if _, err := io.ReadFull(s.input, data); err != nil {
		return value, err
	}
	if err := decode(data, &value); err != nil {
		return value, err
	}
	if len(value.Payload) == 0 || value.Payload[0] != '{' {
		return value, fmt.Errorf("expected object payload")
	}
	var fields map[string]json.RawMessage
	if err := json.Unmarshal(data, &fields); err != nil || len(fields) != 11 {
		return value, fmt.Errorf("missing envelope field")
	}
	if value.Kind != kind || value.Sequence == nil || *value.Sequence != s.readSequence {
		return value, fmt.Errorf("invalid compiler message order")
	}
	s.readSequence++
	if kind == "hello" {
		if value.Protocol != protocolVersion || value.Compiler != compilerRevision || value.Target != runtime.GOOS+"-"+runtime.GOARCH || value.Invocation == "" || value.Project == "" {
			return value, fmt.Errorf("compiler handshake mismatch")
		}
		if value.Phase != "probe" && value.Phase != "admission" && value.Phase != "acquisition" {
			return value, fmt.Errorf("unknown compiler phase")
		}
		s.identity = value
	} else if value.Protocol != s.identity.Protocol || value.Compiler != s.identity.Compiler || value.Target != s.identity.Target || value.Invocation != s.identity.Invocation || value.Project != s.identity.Project || value.Phase != s.identity.Phase || !reflect.DeepEqual(value.Context, s.identity.Context) || !reflect.DeepEqual(value.Source, s.identity.Source) {
		return value, fmt.Errorf("compiler identity mismatch")
	}
	return value, nil
}

func (s *session) write(kind string, payload any) error {
	frame := s.identity
	sequence := s.writeSequence
	frame.Kind, frame.Sequence = kind, &sequence
	s.writeSequence++
	data, err := json.Marshal(payload)
	if err != nil {
		return err
	}
	frame.Payload = data
	data, err = json.Marshal(frame)
	if err != nil {
		return err
	}
	if len(data) > frameLimit || len(data)+4 > outputLimit-s.outputBytes {
		return fmt.Errorf("compiler output limit")
	}
	s.outputBytes += len(data) + 4
	if err := binary.Write(s.output, binary.BigEndian, uint32(len(data))); err != nil {
		return err
	}
	_, err = s.output.Write(data)
	return err
}

func exchange(input io.Reader, output io.Writer) error {
	s := session{input: input, output: output}
	hello, err := s.read("hello")
	if err != nil {
		return err
	}
	var empty struct{}
	if err := decode(hello.Payload, &empty); err != nil {
		return err
	}
	if err := s.write("ready", map[string]any{"target": runtime.GOOS + "-" + runtime.GOARCH, "compiler_version": compilerVersion()}); err != nil {
		return err
	}
	request, err := s.read("request")
	if err != nil {
		return err
	}
	var operation struct {
		Operation string `json:"operation"`
		Name      string `json:"name,omitempty"`
		Config    string `json:"config,omitempty"`
	}
	if err := decode(request.Payload, &operation); err != nil {
		return err
	}
	var result any
	if operation.Operation == "config" {
		result, err = compilerConfig(&s, operation.Config)
	} else if operation.Operation == "program" {
		result, err = compilerProgram(&s, operation.Config, "")
	} else if operation.Operation == "occurrences" {
		if s.identity.Phase != "acquisition" || s.identity.Context == nil || s.identity.Source == nil || *s.identity.Source != operation.Name || !virtualPath(operation.Name) {
			return fmt.Errorf("invalid occurrence request identity")
		}
		result, err = compilerProgram(&s, operation.Config, operation.Name)
	} else {
		result, err = compilerResult(operation.Operation, operation.Name)
	}
	if err != nil {
		return err
	}
	if err := s.write("result", result); err != nil {
		return err
	}
	if err := s.write("terminal", map[string]int{"host_requests": s.hostRequests, "results": 1, "positions": s.positions}); err != nil {
		return err
	}
	var extra [1]byte
	if n, err := input.Read(extra[:]); n != 0 || err != io.EOF {
		return fmt.Errorf("trailing compiler input")
	}
	return nil
}
