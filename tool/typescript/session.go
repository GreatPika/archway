package main

import (
	"bytes"
	"encoding"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"io"
	"reflect"
	"runtime"
	"strconv"
	"strings"
	"unicode/utf8"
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

// A consumed reply does not order the parent's independent flush notification.
// Wait for its explicit fence before issuing another host operation or result.
func (s *session) readHostReply() (envelope, error) {
	reply, err := s.read("host_reply")
	if err != nil {
		return reply, err
	}
	ready, err := s.read("host_ready")
	if err == nil {
		err = decode(ready.Payload, &struct{}{})
	}
	return reply, err
}

func (s *session) write(kind string, payload any) error {
	frame := s.identity
	sequence := s.writeSequence
	frame.Kind, frame.Sequence = kind, &sequence
	s.writeSequence++
	budget := min(frameLimit, outputLimit-s.outputBytes-4)
	if budget < 0 {
		return fmt.Errorf("compiler output limit")
	}
	frame.Payload = nil
	// The extra four bytes stand for the temporary null payload. Counting the
	// real payload next replaces it without serializing either oversized value.
	size := outputSizer{remaining: budget + 4}
	if err := size.value(reflect.ValueOf(frame)); err != nil {
		return err
	}
	if err := size.value(reflect.ValueOf(payload)); err != nil {
		return err
	}
	expected := budget - size.remaining
	data, err := json.Marshal(payload)
	if err != nil {
		return err
	}
	frame.Payload = data
	data, err = json.Marshal(frame)
	if err != nil {
		return err
	}
	if len(data) != expected {
		return fmt.Errorf("compiler output size mismatch: got %d expected %d", len(data), expected)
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
		Operation string            `json:"operation"`
		Name      string            `json:"name,omitempty"`
		Config    string            `json:"config,omitempty"`
		Cells     []acquisitionCell `json:"cells,omitempty"`
	}
	if err := decode(request.Payload, &operation); err != nil {
		return err
	}
	if operation.Operation != "acquisition" && operation.Cells != nil {
		return fmt.Errorf("unexpected issued cells")
	}
	var result any
	if operation.Operation == "acquisition" {
		if s.identity.Phase != "acquisition" || s.identity.Context != nil || s.identity.Source != nil {
			return fmt.Errorf("invalid project acquisition identity")
		}
		result, err = compilerAcquisition(&s, operation.Config, operation.Cells)
	} else if operation.Operation == "config" {
		result, err = compilerConfig(&s, operation.Config)
	} else if operation.Operation == "program" {
		result, err = compilerProgram(&s, operation.Config, "", false)
	} else if operation.Operation == "occurrences" || operation.Operation == "resolution" {
		if s.identity.Phase != "acquisition" || s.identity.Context == nil || s.identity.Source == nil || *s.identity.Source != operation.Name || !virtualPath(operation.Name) {
			return fmt.Errorf("invalid occurrence request identity")
		}
		result, err = compilerProgram(&s, operation.Config, operation.Name, operation.Operation == "resolution")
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

// This preflight covers the peer's closed output shapes; encoding/json remains
// the byte encoder. Reject encoding hooks and unsupported shapes before they can
// execute or allocate. No reflected metadata or project state is cached.
type outputSizer struct{ remaining int }

func (s *outputSizer) charge(size int) error {
	if size > s.remaining {
		return fmt.Errorf("compiler output limit")
	}
	s.remaining -= size
	return nil
}

func (s *outputSizer) text(text string) error {
	if err := s.charge(2); err != nil {
		return err
	}
	for i := 0; i < len(text); {
		width, encoded := 1, 1
		switch c := text[i]; {
		case c == '"' || c == '\\' || c == '\b' || c == '\f' || c == '\n' || c == '\r' || c == '\t':
			encoded = 2
		case c < 0x20 || c == '<' || c == '>' || c == '&':
			encoded = 6
		case c >= utf8.RuneSelf:
			r, n := utf8.DecodeRuneInString(text[i:])
			width, encoded = n, n
			if r == utf8.RuneError && n == 1 {
				// The pinned Go 1.27 JSON encoder emits a UTF-8 U+FFFD.
				encoded = 3
			} else if r == '\u2028' || r == '\u2029' {
				encoded = 6
			}
		}
		if err := s.charge(encoded); err != nil {
			return err
		}
		i += width
	}
	return nil
}

func (s *outputSizer) value(value reflect.Value) error {
	if !value.IsValid() {
		return s.charge(4)
	}
	kind := value.Kind()
	if kind == reflect.Interface || kind == reflect.Pointer {
		if value.IsNil() {
			return s.charge(4)
		}
		if kind == reflect.Interface {
			return s.value(value.Elem())
		}
	}
	if value.Type() == reflect.TypeFor[json.RawMessage]() && value.IsNil() {
		return s.charge(4)
	}
	if value.Type().Implements(reflect.TypeFor[json.Marshaler]()) || value.Type().Implements(reflect.TypeFor[encoding.TextMarshaler]()) {
		return fmt.Errorf("unsupported compiler output encoding hook")
	}
	switch kind {
	case reflect.Pointer:
		return s.value(value.Elem())
	case reflect.String:
		if value.Type() == reflect.TypeFor[json.Number]() {
			return fmt.Errorf("unsupported compiler output number")
		}
		return s.text(value.String())
	case reflect.Bool:
		if value.Bool() {
			return s.charge(4)
		}
		return s.charge(5)
	case reflect.Int, reflect.Int8, reflect.Int16, reflect.Int32, reflect.Int64:
		var digits [20]byte
		return s.charge(len(strconv.AppendInt(digits[:0], value.Int(), 10)))
	case reflect.Uint, reflect.Uint8, reflect.Uint16, reflect.Uint32, reflect.Uint64, reflect.Uintptr:
		var digits [20]byte
		return s.charge(len(strconv.AppendUint(digits[:0], value.Uint(), 10)))
	case reflect.Map:
		if value.IsNil() {
			return s.charge(4)
		}
		if value.Type().Key().Kind() != reflect.String {
			return fmt.Errorf("unsupported compiler output map")
		}
		if err := s.charge(2); err != nil {
			return err
		}
		entries := value.MapRange()
		first := true
		for entries.Next() {
			if !first {
				if err := s.charge(1); err != nil {
					return err
				}
			}
			first = false
			if err := s.text(entries.Key().String()); err != nil {
				return err
			}
			if err := s.charge(1); err != nil {
				return err
			}
			if err := s.value(entries.Value()); err != nil {
				return err
			}
		}
		return nil
	case reflect.Array, reflect.Slice:
		if kind == reflect.Slice && value.IsNil() {
			return s.charge(4)
		}
		if value.Type().Elem().Kind() == reflect.Uint8 {
			return fmt.Errorf("unsupported compiler output bytes")
		}
		if err := s.charge(2); err != nil {
			return err
		}
		for i := 0; i < value.Len(); i++ {
			if i != 0 {
				if err := s.charge(1); err != nil {
					return err
				}
			}
			if err := s.value(value.Index(i)); err != nil {
				return err
			}
		}
		return nil
	case reflect.Struct:
		if err := s.charge(2); err != nil {
			return err
		}
		first := true
		for i := 0; i < value.NumField(); i++ {
			field := value.Type().Field(i)
			if field.PkgPath != "" {
				continue
			}
			name, option, _ := strings.Cut(field.Tag.Get("json"), ",")
			if name == "-" {
				continue
			}
			if field.Anonymous || name == "" || (option != "" && option != "omitempty") {
				return fmt.Errorf("unsupported compiler output field")
			}
			v := value.Field(i)
			if option == "omitempty" && emptyOutputField(v) {
				continue
			}
			if !first {
				if err := s.charge(1); err != nil {
					return err
				}
			}
			first = false
			if err := s.text(name); err != nil {
				return err
			}
			if err := s.charge(1); err != nil {
				return err
			}
			if err := s.value(v); err != nil {
				return err
			}
		}
		return nil
	default:
		return fmt.Errorf("unsupported compiler output shape")
	}
}

func emptyOutputField(value reflect.Value) bool {
	switch value.Kind() {
	case reflect.Array, reflect.Map, reflect.Slice, reflect.String:
		return value.Len() == 0
	case reflect.Bool, reflect.Int, reflect.Int8, reflect.Int16, reflect.Int32, reflect.Int64, reflect.Uint, reflect.Uint8, reflect.Uint16, reflect.Uint32, reflect.Uint64, reflect.Uintptr, reflect.Interface, reflect.Pointer:
		return value.IsZero()
	}
	return false
}
