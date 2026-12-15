# ADR-0008: Use Dart filesystem APIs for inspection and writes

- Status: accepted
- Date: 2026-11-27
- Implementation state: implemented
- Current owners:
  - lib/src/io/physical_paths.dart
  - lib/src/io/file_output.dart
  - lib/src/bootstrap/bootstrap.dart
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

Bundling a native filesystem bridge required platform builds and extra
installation machinery for a Dart CLI.

## Decision

Use `dart:io` for tracing, type checks, exclusive creation and writes. Target
ordinary working copies.

## Rationale

The SDK supplies the operations needed on stable entries and keeps the package
installable without a native toolchain.

## Consequences

Type checks and opening remain separate. Concurrent replacement and raw
link-byte fidelity are outside the guarantee. Failed initialization can leave
files for manual recovery.

## Current owners and enforcement

[Physical path tests](../../test/physical_paths_test.dart) and [bootstrap tests](../../test/bootstrap_test.dart) exercise refusal and recovery.
