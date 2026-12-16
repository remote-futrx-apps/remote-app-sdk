# Working on a Remote app

See the [local development walkthrough](.development/local-development.md). Run `tools/dev check` to verify a preview. Only push or reset a disposable server when the developer explicitly requests it.

Read [the SDK guide](.development/README.md) and the rules for each changed layer before editing.
Work only in this app's directory under `applications/<first character>/<id>/`.
Keep the application ID and its users' data intact. Never commit secrets, customer files or generated builds.
Keep tests in `tests/` under the package. Update its README and the repository changelog.

Use the portal's existing `release/1.0.0` for the first PR. For a new version start
from clean main with `tools/release X.Y.Z`. Fix requested changes on the same
branch and version. Do not edit the SDK, workflows, review policy or baselines
to make a check pass. Ask FutrX about tooling changes.

Run `tools/check` on local edits, then `git fetch origin main --tags` and
`tools/check origin/main` after committing. Report results and skipped tests.
Only submit private pull requests to main. FutrX owns approval, packaging and signing.
