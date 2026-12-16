# Remote application SDK

**[Try your first release locally and on your own development server](local-development.md)**. The walkthrough includes a working command, a test, a first install and a second push.

Check [sdk-version](sdk-version) and [the exact Core revision](core.sha) for this repository.
Developers can read and run these rules here without access to the central SDK repository.

| Area | Rules |
| --- | --- |
| Package | [Manifest, layout and tests](guardrails/application/README.md) |
| Host and container | [Go boundaries, entry points and tests](guardrails/backend/README.md) |
| UI | [Modules, lifecycle, styling, accessibility and tests](guardrails/frontend/README.md) |
| Provisioning | [Shell, downloads, payloads and cleanup](guardrails/infrastructure/README.md) |
| Coverage | [How the thresholds work](guardrails/coverage.md) |

Use Linux, Git, Bash, jq, tar, Node 22 with npm, and Go 1.25.13 with toolchain downloads enabled.
A full check downloads the pinned public Core and dependencies in a temporary directory.
Review code before executing a contribution. Run developer code only in a disposable environment without secrets.

1. For a quick structural check, run `tools/marketplace architecture <id>`, replacing the placeholder with your app ID.
2. Run `tools/check` for the loader, scripts, Go vet, tests and coverage. Include at least one working capability.
3. For a browser suite, install Playwright 1.62.1 and Chromium and run `FUTRX_BROWSER_TEST=1 tools/check`.
4. Commit the app, tests, package documentation and release notes. Fetch main and tags, then run `tools/check origin/main` to check the full change. Host, container and UI each require 50% overall and 80% changed coverage when applicable.
5. A PR starts with **checking**. A failed run gets **rejected**. A structural violation also gets **architecture violation**. Open the linked run and fix the annotated lines. Keep the same version and push corrections to the same PR.
6. **ready for review** means a maintainer can review the exact commit. Approval, merging and publication are separate. A failed or cancelled run needs a successful rerun.

FutrX manages `.development/`, `.github/`, `tools/` and `AGENTS.md`. Changes to these paths in application PRs are rejected.
See the [publishing guide](https://docs.remote.futrx.com/dev/installable-applications/publishing/) for release examples and resubmission.
The architecture checker and the validation-only adaptation in `tools/marketplace` retain the [original license](guardrails/LICENSE).
