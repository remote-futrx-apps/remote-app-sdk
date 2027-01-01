# Remote application SDK

**[Build a private ZIP or preview your app](local-development.md)**. The walkthrough includes a working command, a test, a first install and a second push.

Check [sdk-version](sdk-version) and [the exact Core revision](core.sha) for this repository.
Developers can read and run these rules here without access to the central SDK repository.

| Area | Rules |
| --- | --- |
| Package | [Manifest, layout and tests](guardrails/application/README.md) |
| Host and container | [Go boundaries, entry points and tests](guardrails/backend/README.md) |
| FutrX app | [Create, build and turn it off](local-development.md#add-a-futrx-app) |
| UI | [Modules, lifecycle, styling, accessibility and tests](guardrails/frontend/README.md) |
| Provisioning | [Shell, downloads, payloads and cleanup](guardrails/infrastructure/README.md) |
| Coverage | [How the thresholds work](guardrails/coverage.md) |

Use Linux, Git, Bash, jq, tar, Node 22 with npm, and Go 1.25.13 with toolchain downloads enabled.
A full check downloads the pinned public Core and dependencies in a temporary directory.
Review code before executing a contribution. Run developer code only in a disposable environment without secrets.

1. For a quick structural check, run `tools/marketplace architecture <id>`, replacing the placeholder with your app ID.
2. Run `tools/check` for the loader, scripts, Go vet, tests and coverage. Include at least one working capability.
3. For a browser suite, install Playwright 1.62.1 and Chromium and run `FUTRX_BROWSER_TEST=1 tools/check`.
4. Commit the app, tests and package documentation. Fetch main, then run `tools/check origin/main` to check the full change. Host, container and UI each require 50% overall and 80% changed coverage when applicable.
5. GitHub runs the same check on pull requests and on `main`. If it fails, open the run and fix the annotated lines.
6. Validated package changes on `main` [submit automatically unless you opt out](../CONTRIBUTING.md#automatic-submission). FutrX independently builds, scans and tests the released commit and reviews its security. Every version needs approval before going live.

`version` in `application.json` needs a numeric MAJOR.MINOR.PATCH. `tools/check` prints a note when it is not higher than the live version. You can still merge, but that version cannot go live.

FutrX manages `.development/`, `.github/`, `tools/`, `AGENTS.md` and `CONTRIBUTING.md`. Pull requests that change these paths in an app fail the check.
See the [publishing guide](https://docs.remote.futrx.com/dev/installable-applications/publishing/) for more about releases.
The architecture checker and the validation-only adaptation in `tools/marketplace` retain the [original license](guardrails/LICENSE).
