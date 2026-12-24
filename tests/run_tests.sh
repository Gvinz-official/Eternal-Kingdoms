#!/usr/bin/env bash
# Imports the project, runs all automated tests and fails on any script error.
# Usage: tests/run_tests.sh [filter]     (GODOT env var overrides the binary)
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p tests/output

"$GODOT" --headless --path . --import > tests/output/import.log 2>&1
if grep -E "SCRIPT ERROR|Parse Error|Failed to load|ERROR:" tests/output/import.log; then
	echo "Import reported errors (see tests/output/import.log)"
	exit 1
fi

args=()
if [[ $# -gt 0 ]]; then args=(-- "--filter=$1"); fi
"$GODOT" --headless --path . -s res://tests/run_tests.gd "${args[@]}" 2>&1 | tee tests/output/tests.log
status=${PIPESTATUS[0]}
# The only engine error a test provokes on purpose: parsing the deliberately
# damaged save of test_progression.gd. Any other error fails the run.
EXPECTED_ERROR="ConfigFile parse error at user://test_progression_unit.cfg"
if grep -E "SCRIPT ERROR|Parse Error|ERROR:" tests/output/tests.log | grep -qv "$EXPECTED_ERROR"; then
	echo "Script errors were reported during the test run"
	exit 1
fi
if grep -qiE "were leaked|leaked at exit" tests/output/tests.log; then
	echo "Objects were leaked during the test run (rerun godot with --verbose for details)"
	exit 1
fi
exit "$status"
