# Changelog

## 0.1.0

Initial Dart-only preview release.

- Declare module ownership, public files and explicit direct dependencies in a
  version 1 architecture policy.
- Validate policies, query ownership and permissions, inspect prepared Dart
  projects, and export declared dependencies as Mermaid.
- Initialize architecture.yaml and ARCHITECTURE.md with exclusive creation and explicit residual reporting.
- Install the ordinary Dart executable package from the v0.1.0 Git tag using
  Dart SDK 3.13.3; no bundled libraries, C/FFI code or build hooks.
- Keep policy, evidence acquisition, assessment, CLI and filesystem
  responsibilities separated by explicit acyclic Dart library imports.

This preview is distributed through Git, not pub.dev or a standalone installer.
Automated Linux, macOS and Windows CI checks cover tests and Dart installation;
results record actual hosts and fixture skips. A separate manual OS/filesystem
matrix is not a stable-release requirement.

Filesystem operations use `dart:io` and assume an ordinary working copy. This
source revision retires raw OS link-byte fidelity and handle-relative no-follow
writes; checks and opening can race with path replacement. Init leaves created
paths in place after failure for manual recovery. Policy and JSON schema versions
remain 1. Test processes use Dart capture with direct-child cleanup, without
custom Windows Job/pipe or raw filesystem fixtures.
