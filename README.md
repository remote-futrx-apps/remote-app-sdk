# Remote application SDK

Everything you need to build an app for [Remote](https://remote.futrx.com/).
Use this repository as the starting point for a new app. There are two ways
to ship one.

| | Private app | Marketplace app |
| --- | --- | --- |
| **Who can install it** | You, on servers where you are an administrator | Any Remote administrator |
| **Approval** | None | FutrX approves you once, then checks and approves every release |
| **Signed** | No. The server needs Developer Mode | Yes, by FutrX after review |
| **Start here** | [Build a private app](#build-a-private-app) | [Create an application](https://remote.futrx.com/apps/create/) |

## Build a private app

Use Linux or WSL2 with Git, Bash, jq, tar, Go 1.25.13, Node 22 and npm.

1. Select **Use this template** on GitHub and name your repository
   `remote-app-<id>`. Clone it and create the app with the same ID.

   ```sh
   tools/start my-tool "My tool" "What it does for the user"
   ```

2. Write the app in `applications/m/my-tool/`. It needs a Go host backend
   or container command, and tests. The [walkthrough](.development/local-development.md)
   has a small working example to copy.
3. Build it. This runs the architecture checks and writes one ZIP for each
   CPU architecture to `dist/`.

   ```sh
   tools/build
   ```

4. On your Remote server, open **Settings → Applications → Installed**, turn
   on **Developer Mode** and choose **Upload private application**. Pick the
   ZIP for the architecture shown there, then install the app.

To update it, increase `version` in `application.json`, build and upload again.

**Only upload code you trust.** A private app is unsigned and nobody has
reviewed it. It can run with the server's privileges and act as signed-in
users. Developer Mode is off by default.

## Publish in the marketplace

Start from [Create an application](https://remote.futrx.com/apps/create/).
It sets up a private repository for you with this SDK and your new app on `main`.

1. Build the app in feature branches and merge them into `main`.
2. On GitHub, open **Releases → Draft a new release**, use a tag like `v1.0.0`
   and select **Publish release**. This asks FutrX to check that version.
3. If something needs fixing, the release becomes a draft again. Fix it and publish
   the same version again.

Your app goes live after it passes and FutrX approves it. FutrX sends your app's
source code and scan results to Security Reviewer, an external AI service
that checks apps for security issues.
Follow [Develop and release your app](CONTRIBUTING.md) for the details.

To submit validated package changes automatically, [enable automatic
submission](CONTRIBUTING.md#automatic-submission) in your app repository.
This is optional and keeps the same marketplace approval process.

FutrX signs approved releases. The signing key is never part of this SDK.

## Reference

- [SDK rules and checks](.development/README.md)
- [Developer guide](https://docs.remote.futrx.com/dev/installable-applications/)
- [Publishing guide](https://docs.remote.futrx.com/dev/installable-applications/publishing/)
- [Maintaining the SDK](.development/maintainers/README.md), for FutrX only

## Licensing

You own the app you write. [LICENSE](LICENSE) covers the SDK's tooling, and the
architecture checks keep their [AGPL license](.development/guardrails/LICENSE).
New apps start under [private development terms](APPLICATION-LICENSE.md). Change
them if you want to, and record the rights holder and any third-party licenses
in the app's README. Agree on distribution terms with FutrX before publishing
in the marketplace.
