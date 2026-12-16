# Test coverage

Run `tools/check` at the repository root. To check a committed PR against the latest main, run `git fetch origin main --tags` followed by `tools/check origin/main`. For a fast structural check use `tools/marketplace architecture <id>`.

## What blocks a change

Each present layer must meet **both** minimums independently.

| Layer | Required tests | Overall | New or changed code |
| --- | --- | ---: | ---: |
| Go host | `*_test.go` under `tests/backend/` outside `container/` | 50% of statements | 80% of statements in changed blocks |
| Go container | `*_test.go` under `tests/backend/container/` | 50% of statements | 80% of statements in changed blocks |
| UI | `*.test.mjs` under `tests/ui/scripts/` matching its source module | 50% of lines | 80% of changed lines |

A missing layer has no minimum. A present layer with no measurements fails.
The checker compares exact counts before rounding for display. If a layer
has no changed blocks or lines, only its overall minimum applies. The
architecture report identifies the first uncovered location for each missed
minimum. A test failure also blocks validation.

- [Go](backend/README.md#test-coverage) uses the catalog module's coverage
  profile for all application backend packages, including entry points.
  Code reached by any instrumented test binary counts once. When a changed
  line intersects a Go coverage block, all statements in that block count
  toward changed coverage. Separate, uninstrumented executables contribute
  no hits.
- [UI](frontend/README.md#test-coverage) uses Node's LCOV line hits across
  production JavaScript in `ui/scripts/`. The denominator includes every
  source line, even in a module no test imports. Tests, browser harnesses
  and third-party distributions are outside that directory. Chromium checks run separately and do not supply Node hits.
  Enable them locally with `FUTRX_BROWSER_TEST=1` and Playwright installed.

## Which changes count

Local checks compare the working tree with HEAD, including staged, unstaged
and untracked production code. A new path counts in full. Removed lines
have no coverage requirement. To check a branch including earlier commits,
set the comparison commit explicitly.

```sh
git fetch origin main --tags
tools/check origin/main
```

PRs compare against the target commit. Private staging uses the previous reviewed package snapshot or an empty tree for new apps. Profiles stay out of distribution archives.
