# Working on a Remote app

See the [local development walkthrough](.development/local-development.md). Run `tools/dev check` to verify a preview. Only push or reset a disposable server when the developer explicitly requests it.

Read [the SDK guide](.development/README.md) and the rules for each changed layer before editing.
Work only in this app's directory under `applications/<first character>/<id>/`.
Keep the application ID and its users' data intact. Never commit secrets, customer files or generated builds.
Keep tests in `tests/` under the package. Update its README when behavior changes.

Use feature branches and merge them into `main`. Merging never puts an app live.
Set `version` in `application.json` higher than the live version. Keep the same
number while fixing a release that was turned back into a draft.
Do not edit the SDK, workflows or baselines to make a check pass. Ask FutrX about tooling changes.

Run `tools/check` on local edits, then `git fetch origin main` and
`tools/check origin/main` after committing. Report results and skipped tests.
Only publish a GitHub release when the developer explicitly requests it. See
[how to publish](CONTRIBUTING.md#publish-a-release). FutrX owns approval, packaging and signing.
