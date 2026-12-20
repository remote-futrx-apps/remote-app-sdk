# Maintaining the SDK

For FutrX maintainers. New apps start as a copy of this repository, so these
files appear there too. They do nothing in an app repository.

GitHub must have **Settings → Template repository** turned on here. The form at
[Create an application](https://remote.futrx.com/apps/create/) generates each
app from `main`.

## Release the SDK

1. Edit the SDK here, including its Core commit and `sdk-version`. Keep the
   architecture baseline empty. Run the steps in
   [the SDK workflow](../../.github/workflows/sdk.yml) and check a real app.
2. After review, tag the exact `main` commit with its version, for example
   `v1.3.0`. Keep tags immutable. A version change never updates an app manifest.
3. From a clean checkout at that tag, an organization owner with GitHub CLI and
   SSH access runs `.development/maintainers/rollout v1.3.0`. This fast-forwards
   `main` in every active private app and the marketplace's copy of the checks.
   It never force-pushes. Re-run it after resolving a conflict. Merge `main`
   into open feature branches before checking them again.
4. To stage a change without pushing, run
   `.development/maintainers/sync ../remote-app-example`. Append more checkouts
   to update them together. Add `--verify` to report differences only. When you
   drop a file from the SDK, add it to `retired` in that script so apps lose it too.

A rollout replaces `.development/`, `.github/`, `tools/`, `AGENTS.md` and
`CONTRIBUTING.md`. The README and licenses belong to each app after it is created.

## Trust

The application checker is adapted from revision d4f32c34 of
`futrx-com/remote-applications` and keeps its AGPL notice. The Go SDK and loader
come from the pinned public Remote Core.

Validation in an app repository has read access and only helps its developer.
It never grants approval. When someone publishes a release, the marketplace checks
that commit with its own copy of these checks and ignores the tooling in the app's repository.
