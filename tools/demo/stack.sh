#!/usr/bin/env bash
#
# The demo's 3-layer stack: a "clamped area" feature that climbs the
# dependency graph, one package per layer.
#
#   layer 1  math      Clamp()                   tests: arith, shapes, report
#   layer 2  geometry  ClampedRectangleArea()    tests: shapes, report
#   layer 3  app       FormatClampedAreaReport() tests: report
#
# Usage (from the repo root):
#   tools/demo/stack.sh prepare   # create all 3 layers with gh stack and push them,
#                                 # but don't open PRs (run `gh stack submit` live)
#   tools/demo/stack.sh build     # prepare + open the PRs
#   tools/demo/stack.sh layer N   # just write layer N's code change (for doing it live)
#   tools/demo/stack.sh fix       # the reviewer's requested fix to layer 1
#
# Branch names: demo/1-math-clamp, demo/2-geometry-clamp, demo/3-app-clamp
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

B1=demo/1-math-clamp
B2=demo/2-geometry-clamp
B3=demo/3-app-clamp

# insert_before_ns FILE NAMESPACE  (code on stdin)
# Inserts the code just above the closing "}  // namespace NAMESPACE" line.
insert_before_ns() {
  TEXT="$(cat)" NS="$2" perl -0pi -e 's/(\}  \/\/ namespace \Q$ENV{NS}\E\n?)\z/$ENV{TEXT}\n\n$1/' "$1"
}
# append FILE  (code on stdin)
append() { { echo; cat; } >> "$1"; }

already() { grep -q "$2" "$1" 2>/dev/null; }

layer1() {
  already math/arith.h Clamp && { echo "layer 1 already applied"; return; }
  insert_before_ns math/arith.h math <<'C'
// Limits value to the range [lo, hi].
int Clamp(int value, int lo, int hi);
C
  insert_before_ns math/arith.cc math <<'C'
int Clamp(int value, int lo, int hi) {
  if (value < lo) return lo;
  if (value > hi) return hi;
  return value;
}
C
  append math/arith_test.cc <<'C'
TEST(ArithTest, Clamp) {
  EXPECT_EQ(math::Clamp(5, 0, 10), 5);
  EXPECT_EQ(math::Clamp(-3, 0, 10), 0);
  EXPECT_EQ(math::Clamp(42, 0, 10), 10);
}
C
}

layer2() {
  already geometry/shapes.h ClampedRectangleArea && { echo "layer 2 already applied"; return; }
  insert_before_ns geometry/shapes.h geometry <<'C'
// Area of a rectangle whose sides are each limited to [0, max_side].
int ClampedRectangleArea(int width, int height, int max_side);
C
  insert_before_ns geometry/shapes.cc geometry <<'C'
int ClampedRectangleArea(int width, int height, int max_side) {
  return RectangleArea(math::Clamp(width, 0, max_side),
                       math::Clamp(height, 0, max_side));
}
C
  append geometry/shapes_test.cc <<'C'
TEST(ShapesTest, ClampedRectangleArea) {
  EXPECT_EQ(geometry::ClampedRectangleArea(3, 4, 10), 12);
  EXPECT_EQ(geometry::ClampedRectangleArea(30, 4, 10), 40);
}
C
}

layer3() {
  already app/report.h FormatClampedAreaReport && { echo "layer 3 already applied"; return; }
  insert_before_ns app/report.h app <<'C'
// e.g. FormatClampedAreaReport("room", 30, 4, 10) -> "ROOM: clamped area=40"
std::string FormatClampedAreaReport(const std::string& name, int width, int height,
                                    int max_side);
C
  insert_before_ns app/report.cc app <<'C'
std::string FormatClampedAreaReport(const std::string& name, int width, int height,
                                    int max_side) {
  return text::ToUpper(name) + ": clamped area=" +
         std::to_string(geometry::ClampedRectangleArea(width, height, max_side));
}
C
  append app/report_test.cc <<'C'
TEST(ReportTest, FormatsClampedArea) {
  EXPECT_EQ(app::FormatClampedAreaReport("room", 30, 4, 10), "ROOM: clamped area=40");
}
C
}

# The reviewer asks: "What happens at the boundaries, and what if lo > hi?"
# The fix documents the precondition and tests the boundaries. It only
# touches math/, so the layers above get base-only changes when rebased.
fix() {
  already math/arith_test.cc ClampAtBounds && { echo "fix already applied"; return; }
  perl -pi -e 's|^// Limits value to the range \[lo, hi\]\.$|// Limits value to the range [lo, hi]. Requires lo <= hi.|' math/arith.h
  append math/arith_test.cc <<'C'
TEST(ArithTest, ClampAtBounds) {
  EXPECT_EQ(math::Clamp(0, 0, 10), 0);
  EXPECT_EQ(math::Clamp(10, 0, 10), 10);
}
C
}

commit() { git add -A && git commit -qm "$1" && echo "committed: $1"; }

prepare() {
  if [ -n "$(git status --porcelain)" ]; then
    echo "Commit or stash your changes first." >&2; exit 1
  fi
  git checkout -q main && git pull -q --ff-only
  gh stack init --base main "$B1"
  layer1; commit "math: add Clamp"
  gh stack add "$B2"
  layer2; commit "geometry: add ClampedRectangleArea"
  gh stack add "$B3"
  layer3; commit "app: add FormatClampedAreaReport"
  gh stack push
  echo
  echo "Stack is built and pushed. Next, live:  gh stack view   then   gh stack submit"
}

build() {
  prepare
  gh stack submit
  gh stack view
}

case "${1:-}" in
  prepare) prepare ;;
  build) build ;;
  layer) case "${2:-}" in 1) layer1 ;; 2) layer2 ;; 3) layer3 ;; *) echo "layer 1|2|3" >&2; exit 1 ;; esac ;;
  fix) fix ;;
  *) sed -n '2,20p' "$0"; exit 1 ;;
esac
