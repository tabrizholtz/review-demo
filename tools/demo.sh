#!/usr/bin/env bash
#
# Live walkthrough: make one small edit at a time and show which cc_tests
# Bazel selects for it. Every edit is reverted afterwards.
#
#   tools/demo.sh          # list affected tests for each scenario
#   tools/demo.sh --run    # also run them with bazel test
#
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="--list"
[[ "${1:-}" == "--run" ]] && MODE=""

# Start from a clean git baseline so "changed files" means only our edit.
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  git init -q
fi
if ! git rev-parse --verify -q HEAD >/dev/null; then
  # Repo exists but has no commits yet: record the starting point.
  git add -A
  git -c user.name=demo -c user.email=demo@example.com commit -qm "Baseline"
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Working tree has uncommitted changes; commit or stash them first." >&2
  exit 1
fi

# Undo the current scenario's edit. Also runs if you press Ctrl-C mid-demo,
# so an edit is never left behind.
CURRENT_FILE=""
revert_edit() {
  if [[ -n "$CURRENT_FILE" ]]; then
    git checkout -q -- "$CURRENT_FILE" 2>/dev/null || rm -f "$CURRENT_FILE"
    CURRENT_FILE=""
  fi
}
trap revert_edit EXIT
trap 'echo; echo "Interrupted: reverting the demo edit."; exit 130' INT

scenario() {
  local title="$1" file="$2" expect="$3"
  echo
  echo "======================================================================"
  echo "SCENARIO: $title"
  echo "  edit:    $file"
  echo "  expect:  $expect"
  echo "======================================================================"
  CURRENT_FILE="$file"
  case "$file" in
    *.cc|*.h) echo "// demo edit" >> "$file" ;;
    *)        echo "# demo edit"  >> "$file" ;;   # BUILD files are Starlark
  esac
  tools/affected_tests.sh $MODE || true

  # Leave the edit in place so you can poke at it (git status, git diff,
  # bazel query ...) in another terminal. It's undone when you press Enter.
  if [[ -t 0 ]]; then
    read -r -p $'\n(edit is still in place; press Enter to undo it and go to the next scenario) ' _
  fi
  revert_edit
  return 0
}

scenario "Change a leaf library nobody else uses" \
  strings/text.cc "//strings:text_test, //app:report_test"

scenario "Change a low-level library everything builds on" \
  math/arith.cc   "//math:arith_test, //geometry:shapes_test, //app:report_test"

scenario "Change only a test file" \
  geometry/shapes_test.cc "//geometry:shapes_test"

scenario "Change the top-level library" \
  app/report.cc   "//app:report_test"

scenario "Change a BUILD file" \
  geometry/BUILD.bazel "//geometry:shapes_test, //app:report_test"

scenario "Change a file Bazel doesn't know about" \
  README.md       "(nothing)"

echo
echo "Done. Working tree restored."
