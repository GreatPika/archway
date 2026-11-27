#!/usr/bin/env bash
# Find which test file creates an unwanted path. The consuming project supplies
# its own runner; this helper has no Node, Python, or other project dependency.
# Usage: find-polluter.sh <path_to_check> <test_glob> -- <test_runner> [args...]
# Example: find-polluter.sh '.git' 'src/**/*.test.ts' -- npm test

set -u

if [ "$#" -lt 4 ] || [ "$3" != '--' ]; then
  echo "Usage: $0 <path_to_check> <test_glob> -- <test_runner> [args...]" >&2
  exit 2
fi

pollution_check=$1
test_pattern=${2#./}
shift 3

if [ -e "$pollution_check" ]; then
  echo "Path already exists before any test: $pollution_check" >&2
  exit 2
fi

# `find -path` does not match zero directories for **/, so include the
# collapsed pattern. The file path is appended as one argument to the runner.
collapsed_pattern=${test_pattern//\*\*\//}
test_files=()
while IFS= read -r -d '' test_file; do
  test_files+=("$test_file")
done < <(find . -type f \( -path "./$test_pattern" -o -path "./$collapsed_pattern" \) -print0)

if [ "${#test_files[@]}" -eq 0 ]; then
  echo "No test files match: $test_pattern" >&2
  exit 2
fi

runner_failures=0
for test_file in "${test_files[@]}"; do
  if ! "$@" "$test_file" >/dev/null 2>&1; then
    echo "Test runner failed for: $test_file" >&2
    runner_failures=$((runner_failures + 1))
  fi
  if [ -e "$pollution_check" ]; then
    echo "Polluter: $test_file created $pollution_check"
    exit 1
  fi
done

if [ "$runner_failures" -gt 0 ]; then
  echo "No polluter found, but $runner_failures test run(s) failed; result is inconclusive" >&2
  exit 2
fi

echo "No polluter found among ${#test_files[@]} test file(s)"
