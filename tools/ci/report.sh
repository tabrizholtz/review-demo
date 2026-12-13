#!/usr/bin/env bash
#
# Turn the output of tools/affected_tests.sh (or bazel test) into a Markdown
# report: what changed, and every cc_test with its result, including the ones
# that were skipped because the change can't affect them.
#
#   tools/ci/report.sh <output-file> <all-tests-file> <base-label>
#
# <all-tests-file> holds every cc_test label, one per line
# (bazel query 'kind(cc_test, //...)').
set -euo pipefail
OUT="$1"; ALL="$2"; BASE="${3:-}"

echo "<!-- change-based-test-report -->"
echo "### Change-based testing"
[ -n "$BASE" ] && echo "Compared against: \`$BASE\`"
echo

# Changed files: the indented lines right after "Changed files since ..."
CHANGED="$(awk '/^Changed files since/{c=1; next} c && /^  /{print; next} c{exit}' "$OUT")"
if [ -n "$CHANGED" ]; then
  echo "**Changed files**"
  echo '```'
  echo "$CHANGED" | sed 's/^  //'
  echo '```'
fi

# Results bazel printed, e.g.
#   //app:report_test        (cached) PASSED in 0.2s
#   //strings:text_test               FAILED in 0.3s
RESULTS="$(grep -E '^//[^ ]+ +.*(PASSED|FAILED|FLAKY|TIMEOUT|NO STATUS|INCOMPLETE)' "$OUT" || true)"

ran=0; passed=0; failed=0; skipped=0
ROWS=""
while IFS= read -r t; do
  [ -n "$t" ] || continue
  line="$(printf '%s\n' "$RESULTS" | awk -v t="$t" '$1 == t' | head -1)"
  if [ -z "$line" ]; then
    status="skipped (not affected)"; icon="⚪"; skipped=$((skipped + 1))
  else
    status="$(printf '%s\n' "$line" | sed -E 's/^[^ ]+ +//; s/ +$//')"
    ran=$((ran + 1))
    case "$status" in
      *PASSED*) icon="✅"; passed=$((passed + 1)) ;;
      *)        icon="❌"; failed=$((failed + 1)) ;;
    esac
  fi
  ROWS="$ROWS| $icon | \`$t\` | $status |"$'\n'
done < "$ALL"

echo
echo "**$ran of $((ran + skipped)) tests selected: $passed passed, $failed failed, $skipped skipped as unaffected.**"
echo
echo "| | Test | Result |"
echo "| --- | --- | --- |"
printf '%s' "$ROWS"

EXEC="$(grep -E '^Executed [0-9]+ out of [0-9]+ test' "$OUT" || true)"
[ -n "$EXEC" ] && { echo; echo "Bazel: $EXEC"; }
exit 0
