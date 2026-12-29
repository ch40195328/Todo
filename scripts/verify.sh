#!/bin/bash
# Build and test TodoSprint. Warnings are errors (set in the project).
# Usage: scripts/verify.sh [--sim "iPhone 17"] [--derived /tmp/todosprint-dd] [--unit-only] [--build-only]
set -euo pipefail

SIM="iPhone 17"
DERIVED=""   # note: a derived-data path under /tmp fails inside the Claude Code sandbox (macro plugin); omit it or use a path under your home folder
UNIT_ONLY=0
BUILD_ONLY=0   # compile app and tests but do not run them (works inside the Claude Code sandbox)
while [ $# -gt 0 ]; do
  case "$1" in
    --sim) SIM="$2"; shift 2 ;;
    --derived) DERIVED="$2"; shift 2 ;;
    --unit-only) UNIT_ONLY=1; shift ;;
    --build-only) BUILD_ONLY=1; shift ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARGS=(-project "$ROOT/ToDoSprint/ToDoSprint.xcodeproj" -scheme ToDoSprint
      -destination "platform=iOS Simulator,name=$SIM"
      -parallel-testing-enabled NO)
if [ -n "$DERIVED" ]; then ARGS+=(-derivedDataPath "$DERIVED"); fi
if [ "$UNIT_ONLY" -eq 1 ]; then ARGS+=(-only-testing:ToDoSprintTests); fi

ACTION=test
if [ "$BUILD_ONLY" -eq 1 ]; then ACTION=build-for-testing; fi
xcodebuild "$ACTION" "${ARGS[@]}" 2>&1 | tee /tmp/todosprint-verify.log | tail -25
STATUS=${PIPESTATUS[0]}
if grep "warning:" /tmp/todosprint-verify.log | grep -qv "appintentsmetadataprocessor"; then
  echo "verify: warnings found" >&2
  grep "warning:" /tmp/todosprint-verify.log | grep -v "appintentsmetadataprocessor" | sort -u | head -20 >&2
  exit 1
fi
if [ "$STATUS" -ne 0 ]; then echo "verify: FAILED" >&2; exit "$STATUS"; fi
echo "verify: OK"
