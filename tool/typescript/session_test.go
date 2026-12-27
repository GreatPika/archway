package main

import (
	"bytes"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"runtime"
	"strings"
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
			appendFrame(&input, sessionFrame("host_ready", 2, map[string]any{}))
			appendFrame(&input, sessionFrame("host_reply", 3, map[string]any{"status": "ok", "value": true}))
			appendFrame(&input, sessionFrame("host_ready", 4, map[string]any{}))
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
	appendFrame(&input, sessionFrame("host_ready", 2, map[string]any{}))
	s := session{input: &input, output: &output}
	if _, err := s.read("hello"); err != nil {
		t.Fatal(err)
	}
	filesystem := &virtualFS{session: &s}
	if !filesystem.FileExists("/project/main.ts") {
		t.Fatal("valid host reply refused")
	}
}

// encoding/json is the independent compatibility oracle for the unchanged wire
// bytes. The new guard must accept every legal byte through the exact limit.
func expectedOutputFrame(s *session, kind string, payload any) []byte {
	frame := s.identity
	sequence := s.writeSequence
	frame.Kind, frame.Sequence = kind, &sequence
	data, err := json.Marshal(payload)
	if err != nil {
		panic(err)
	}
	frame.Payload = data
	data, err = json.Marshal(frame)
	if err != nil {
		panic(err)
	}
	return data
}

func TestOutputPreservesEveryPeerKindAndEscapedShape(t *testing.T) {
	text := "<>&\b\f\n\r\t\"\\\x01\x00😀\u2028\u2029\xff"
	for _, test := range []struct {
		kind    string
		payload any
	}{
		{"ready", map[string]any{"target": runtime.GOOS + "-" + runtime.GOARCH, "compiler_version": compilerVersion()}},
		{"host_request", map[string]string{"operation": "read_file", "path": "/project/main.ts"}},
		{"result", map[string]string{"content": text}},
		{"result", configExpansion{Contexts: []configDescriptor{{Config: text, Files: []string{}, References: []string{text}}}, Diagnostics: []configDiagnostic{{Code: 1109, Start: 1, Length: 1}}, Routes: []configRoute{}, Refusals: []map[string]string{}}},
		{"result", sourceOccurrences{Source: text, Module: true, Occurrences: []dependencyOccurrence{{Kind: "require", Specifier: &text, Spelling: text, Candidate: true}}, Gaps: []syntaxGap{}}},
		{"terminal", map[string]int{"host_requests": 6, "results": 1, "positions": 128}},
	} {
		t.Run(test.kind, func(t *testing.T) {
			var output bytes.Buffer
			s := session{output: &output, identity: envelope{Invocation: text, Project: "app", Phase: "acquisition", Context: &text, Source: &text}}
			want := expectedOutputFrame(&s, test.kind, test.payload)
			if err := s.write(test.kind, test.payload); err != nil {
				t.Fatal(err)
			}
			var size uint32
			if err := binary.Read(&output, binary.BigEndian, &size); err != nil {
				t.Fatal(err)
			}
			if int(size) != len(want) || !bytes.Equal(output.Bytes(), want) || s.outputBytes != len(want)+4 {
				t.Fatal("peer output bytes or accounting changed")
			}
		})
	}
}

func TestOutputFrameAndAggregateLimitsAcceptTheLastLegalByte(t *testing.T) {
	for _, delta := range []int{-1, 0, 1} {
		t.Run(fmt.Sprintf("frame%+d", delta), func(t *testing.T) {
			var output bytes.Buffer
			s := session{output: &output}
			empty := expectedOutputFrame(&s, "result", map[string]string{"text": ""})
			payload := map[string]string{"text": strings.Repeat("a", frameLimit+delta-len(empty))}
			err := s.write("result", payload)
			if delta > 0 {
				if err == nil || output.Len() != 0 || s.outputBytes != 0 {
					t.Fatal("first excess frame byte was issued")
				}
			} else if err != nil || output.Len() != frameLimit+delta+4 || s.outputBytes != output.Len() {
				t.Fatalf("legal frame rejected or miscounted: error=%v bytes=%d", err, output.Len())
			}
		})
		t.Run(fmt.Sprintf("aggregate%+d", delta), func(t *testing.T) {
			var output bytes.Buffer
			s := session{output: &output}
			payload := map[string]string{"text": "<>&😀"}
			want := expectedOutputFrame(&s, "result", payload)
			s.outputBytes = outputLimit - len(want) - 4 - delta
			used := s.outputBytes
			err := s.write("result", payload)
			if delta < 0 {
				if err == nil || output.Len() != 0 || s.outputBytes != used {
					t.Fatal("first excess aggregate byte was issued")
				}
			} else if err != nil || output.Len() != len(want)+4 || s.outputBytes != outputLimit-delta {
				t.Fatalf("legal aggregate rejected or miscounted: error=%v bytes=%d charged=%d", err, output.Len(), s.outputBytes)
			}
		})
	}
}

func TestOutputRejectsEscapedIdentityBeforeAllocation(t *testing.T) {
	var output bytes.Buffer
	s := session{output: &output, identity: envelope{Invocation: strings.Repeat("<", frameLimit/2)}}
	var before, after runtime.MemStats
	runtime.ReadMemStats(&before)
	err := s.write("ready", map[string]string{"compiler_version": compilerVersion()})
	runtime.ReadMemStats(&after)
	if err == nil || output.Len() != 0 || after.TotalAlloc-before.TotalAlloc > frameLimit {
		t.Fatalf("oversized escaped envelope allocated before rejection: error=%v bytes=%d allocated=%d", err, output.Len(), after.TotalAlloc-before.TotalAlloc)
	}
}
