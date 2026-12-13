# Change-based testing with Bazel and `cc_test`

A tiny C++ workspace for showing how Bazel can run **only the tests a change can affect**.

## The dependency graph

```
 //math:arith  ◄──  //geometry:shapes  ◄──┐
      ▲                    ▲               ├──  //app:report  ◄──  //app:main (cc_binary)
      │                    │               │          ▲
 arith_test          shapes_test           │     report_test
                                           │
 //strings:text  ◄─────────────────────────┘
      ▲
 text_test
```

| You edit…                 | Tests that must run                                   |
|---------------------------|-------------------------------------------------------|
| `strings/text.cc`         | `text_test`, `report_test`                            |
| `math/arith.cc`           | `arith_test`, `shapes_test`, `report_test`            |
| `geometry/shapes_test.cc` | `shapes_test`                                         |
| `app/report.cc`           | `report_test`                                         |
| `geometry/BUILD.bazel`    | `shapes_test`, `report_test`                          |
| `README.md`               | nothing                                               |

## Run the demo

Needs Bazelisk (`brew install bazelisk` or `npm i -g @bazel/bazelisk`); `.bazelversion` pins Bazel 8.4.2.
googletest and rules_cc come from the Bazel Central Registry.

```bash
bazel test //...            # first run: build everything, all 4 tests pass
tools/demo.sh               # walk through each scenario above, listing the selected tests
tools/demo.sh --run         # same, but also runs them
```

On your own branch:

```bash
tools/affected_tests.sh --list origin/main   # what would run
tools/affected_tests.sh origin/main          # run it
```

## The one query that does the work

```bash
bazel query 'kind(cc_test, rdeps(//..., set(//math:arith.cc)))'
```

- `//math:arith.cc` — a source file is itself a target in Bazel's graph.
- `rdeps(//..., X)` — everything in the workspace that depends on X, transitively.
- `kind(cc_test, …)` — keep only the `cc_test` rules.

`tools/affected_tests.sh` just wraps this: `git diff` → file labels → query → `bazel test`.
A changed `BUILD` file maps to `//pkg:all`; a change to `MODULE.bazel`, `.bazelrc` or `.bazelversion` selects every test.

Try these by hand too:

```bash
bazel query 'deps(//app:report_test)' --output=label | grep -v '@'   # what report_test depends on
bazel query 'rdeps(//..., //strings:text)'                           # who depends on strings
bazel query 'somepath(//app:report_test, //math:arith)'              # why does report_test need math?
```

## Talking points

1. **Bazel already does a version of this for free.** Run `bazel test //...` twice: the second time every
   test says `(cached) PASSED`. Edit `strings/text.cc` and run it again: only `text_test` and
   `report_test` actually execute. Results are keyed on the hash of every input, so an unaffected test is
   never rerun. With a shared remote cache, CI gets this across machines.
2. **The query adds target selection.** Without a warm cache (fresh CI runners), `bazel test //...` still
   has to analyze and build everything. Querying first means unaffected targets are never built at all.
3. **It's trustworthy because deps are declared.** Bazel builds each target in a sandbox containing only
   its declared inputs, so `app/report.cc` can only `#include "strings/text.h"` because `//app:report`
   lists `//strings:text` in `deps`. Try removing that line from `app/BUILD.bazel`: the build fails,
   instead of test selection quietly missing a dependency.
4. **Limits of the simple script.** It works from file paths, so it can't see changes to toolchains,
   `--copt` flags or external dependency versions beyond "global config changed, run everything".
   Production tools hash each target's full configured inputs instead:
   [bazel-diff](https://github.com/Tinder/bazel-diff) and
   [target-determinator](https://github.com/bazel-contrib/target-determinator).
