# Remote application SDK

Publishers can build unsigned private ZIPs with `tools/build` or [test a preview on a disposable dev server](kit/.development/local-development.md) before submitting a release. Run `tests/dev.sh` to test the preview flow with simulated server transport.

FutrX maintains this private repository. Publishers receive the files in
[kit](kit/) inside their own repositories. They do not need access to this
repository or another app. See [the developer instructions](kit/.development/README.md).

## Release the SDK

1. Edit the kit here, including its Core commit and SDK version. Keep the
   architecture baseline empty. Run the tests in the SDK workflow and check
   a real package. Review changes to CI separately from application changes.
2. After review, tag the exact main commit with its version, for example
   `v1.1.0`. Keep tags immutable. A version change never updates an app manifest.
3. From a clean checkout at that tag, a FutrX owner with GitHub CLI and SSH
   access can run `tools/rollout v1.1.0`. This discovers the active private app
   repositories and fast-forwards their main branches, the template and the
   marketplace SDK mirror. It never force-pushes. Re-run after resolving a
   conflict. Bring main into any existing release branches before resubmitting.
4. To stage a change without pushing, use `tools/sync ../remote-app-example`.
   Append additional checkout paths to update them together. Use
   `tools/sync --verify ../remote-app-example ../remote-marketplace` to
   detect different or missing SDK files. Manually retire obsolete paths
   when a file is removed from the kit. Do not copy application code here.

The SDK includes the application checker adapted from the d4f32c34 revision
of Futrx remote-applications. It retains the original AGPL notice and source
under [guardrails](kit/.development/guardrails/LICENSE). The checker's old
packaging, signing and publication commands are excluded. The Go SDK and
loader are supplied by the pinned public Remote Core. Only maintainers
should be able to change marketplace inputs and trusted workflows.

PR validation has read access. The privileged feedback workflow uses only
the target branch's script, GitHub metadata and job results. It marks
failed submissions rejected, rechecks new commits, and never grants merge
or publication approval. Labels are advisory. The independent pre-signing
workflow uses its own copy of this kit and ignores submitted tooling.
