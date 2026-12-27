package main

import (
	"bytes"
	"encoding/binary"
	"encoding/json"
	"runtime"
	"testing"
)

func sessionFrame(kind string, sequence int, payload any) map[string]any {
	return map[string]any{"protocol": protocolVersion, "compiler": compilerRevision,
		"target": runtime.GOOS + "-" + runtime.GOARCH, "invocation": "one", "project": "project",
		"phase": "probe", "context": nil, "source": nil,
		"sequence": sequence, "kind": kind, "payload": payload}
}

func appendFrame(buffer *bytes.Buffer, value any) {
	data, _ := json.Marshal(value)
	_ = binary.Write(buffer, binary.BigEndian, uint32(len(data)))
	buffer.Write(data)
}

func TestSessionHandshakeAndTerminal(t *testing.T) {
	var input, output bytes.Buffer
	appendFrame(&input, sessionFrame("hello", 0, map[string]any{}))
	appendFrame(&input, sessionFrame("request", 1, map[string]any{"operation": "identity"}))
	if err := exchange(&input, &output); err != nil {
		t.Fatal(err)
	}
	for _, kind := range []string{"ready", "result", "terminal"} {
		var length uint32
		if err := binary.Read(&output, binary.BigEndian, &length); err != nil {
			t.Fatal(err)
		}
		data := make([]byte, length)
		if _, err := output.Read(data); err != nil {
			t.Fatal(err)
		}
		var frame map[string]any
		if err := json.Unmarshal(data, &frame); err != nil {
			t.Fatal(err)
		}
		if frame["kind"] != kind {
			t.Fatalf("expected %s, got %v", kind, frame)
		}
	}
	if output.Len() != 0 {
		t.Fatal("trailing response")
	}
}

func TestSessionRejectsForeignIdentityAndUnsequencedRequests(t *testing.T) {
	for _, field := range []string{"protocol", "compiler", "target", "invocation", "project", "phase", "context", "source", "sequence", "kind", "extra"} {
		t.Run(field, func(t *testing.T) {
			var input, output bytes.Buffer
			appendFrame(&input, sessionFrame("hello", 0, map[string]any{}))
			request := sessionFrame("request", 1, map[string]any{"operation": "identity"})
			request[field] = "foreign"
			appendFrame(&input, request)
			if err := exchange(&input, &output); err == nil {
				t.Fatal("foreign frame accepted")
			}
		})
	}
}

func TestSessionRejectsNullHelloPayload(t *testing.T) {
	var input, output bytes.Buffer
	appendFrame(&input, sessionFrame("hello", 0, nil))
	appendFrame(&input, sessionFrame("request", 1, map[string]any{"operation": "identity"}))
	if err := exchange(&input, &output); err == nil {
		t.Fatal("null hello payload accepted")
	}
}

func TestSessionRejectsNullHelloSequence(t *testing.T) {
	var input, output bytes.Buffer
	hello := sessionFrame("hello", 0, map[string]any{})
	hello["sequence"] = nil
	appendFrame(&input, hello)
	appendFrame(&input, sessionFrame("request", 1, map[string]any{"operation": "identity"}))
	if err := exchange(&input, &output); err == nil {
		t.Fatal("null hello sequence accepted")
	}
}

// A malformed host reply must stop the FS before another request is issued;
// projecting an invalid shape to false would turn protocol failure into absence.
func TestHostReplyShapesStopFurtherRequests(t *testing.T) {
	for name, reply := range map[string]map[string]any{
		"missing_value":     {"status": "ok"},
		"wrong_type":        {"status": "ok", "value": "true"},
		"foreign_field":     {"status": "ok", "value": true, "content": "unexpected"},
		"absent_with_value": {"status": "absent", "value": false},
	} {
		t.Run(name, func(t *testing.T) {
			var input, output bytes.Buffer
			appendFrame(&input, sessionFrame("hello", 0, map[string]any{}))
			appendFrame(&input, sessionFrame("host_reply", 1, reply))
			appendFrame(&input, sessionFrame("host_reply", 2, map[string]any{"status": "ok", "value": true}))
			s := session{input: &input, output: &output}
			if _, err := s.read("hello"); err != nil {
				t.Fatal(err)
			}
			filesystem := &virtualFS{session: &s}
			if filesystem.FileExists("/project/main.ts") {
				t.Fatalf("invalid reply accepted: %v", reply)
			}
			issued := output.Len()
			if filesystem.FileExists("/project/next.ts") || output.Len() != issued {
				t.Fatalf("issuance continued after invalid reply: %v", reply)
			}
		})
	}
	var input, output bytes.Buffer
	appendFrame(&input, sessionFrame("hello", 0, map[string]any{}))
	appendFrame(&input, sessionFrame("host_reply", 1, map[string]any{"status": "ok", "value": true}))
	s := session{input: &input, output: &output}
	if _, err := s.read("hello"); err != nil {
		t.Fatal(err)
	}
	filesystem := &virtualFS{session: &s}
	if !filesystem.FileExists("/project/main.ts") {
		t.Fatal("valid host reply refused")
	}
}
