# Build a private application

Run `./tools/build` from the SDK-equipped application repository on Linux
or WSL2. Use the prerequisites below and one application under
`applications/<first letter>/<id>/`. The build reads local edits, requires
a numeric MAJOR.MINOR.PATCH version and needs no Git remote or publishing
credentials. It fetches pinned Core and tool dependencies. The source stays
on your machine.

Choose the matching `dist/<id>@<version>-linux-amd64.zip` or
`dist/<id>@<version>-linux-arm64.zip`. Each includes static executables,
the manifest, README, skills, supported infrastructure files and UI assets.
The builder minifies first-party JavaScript and CSS. Inspect scripts, skills
and browser assets for sensitive data before sharing a ZIP.

On a Remote release with Developer Mode, open Settings → Applications →
Installed. Enable Developer Mode and upload the matching ZIP. The server
checks the signed catalog for reserved IDs. Install the app in its intended
scope. For updates, increase the version and repeat. These builds are
unsigned and receive no marketplace review. Trusting one can grant code
access to the server and users’ sessions.

## Try your first release on your own server

You can try uncommitted changes before opening a pull request. Run these
commands from your private app clone, on `release/1.0.0` for the first release.
Keep the manifest at `1.0.0` throughout development. Substitute your app ID for
`sample` and your development server's DNS name for `dev.example.com`.

| Command | What it does |
| --- | --- |
| `tools/check` | Runs the loader, architecture rules, tests and coverage locally. |
| `tools/dev check` | Compiles a preview and checks that the Remote runtime can load it. Requires no server. |
| `tools/dev push dev.example.com` | Builds from local files and replaces Remote on your dedicated development machine. |
| `git push origin HEAD` | Sends committed changes to your private GitHub branch for review. |

**Use a disposable server with test data only.** A preview rebuilds Remote
itself, runs Core migrations and restarts the service. Host backends can run
with the service's privileges, and UI code can act as the signed-in user.
Only run trusted code. Never use a production or shared server.

## 1. Build a working capability

Use Linux (amd64 or arm64), Bash, Git, jq, tar, Go 1.25.13 with toolchain
downloads enabled, Node 22 and npm. The SDK fetches the pinned public Core
and dependencies. No access to other apps or marketplace credentials is needed.

The portal has already created your manifest and README. A server preview needs
a working Go host backend or container command. If you have one, skip the
example. For a first exercise in a fresh `sample` app, create these two files.
Replace the example with your own functionality before submitting.

`applications/s/sample/backend/container/cmd/sample/main.go`

```go
package main

import "fmt"

func main() {
	fmt.Println("First build")
}
```

`applications/s/sample/tests/backend/container/cmd/sample/main_test.go`

```go
package main

func Example() {
	main()
	// Output: First build
}
```

Run `tools/check`, then `tools/dev check`. Look for
`Verified preview sample 1.0.0-dev.…`. Both commands remove their temporary
builds. Fix any reported errors before continuing. For the full set of rules
and optional browser tests, see the [SDK guide](README.md).

## 2. Prepare one development server per app

1. Install [Remote](https://remote.futrx.com/) normally on a disposable Linux
   machine with the same CPU architecture as your development environment.
   Use the default installation and data directories, a working LXD project,
   HTTPS with a DNS A record and a current Core compatible with
   [the SDK pin](core.sha). The server needs Git, tar, npm, Go and systemd.
   Complete administrator setup and create a test project.
2. Use a dedicated SSH key and verify the host fingerprint with the server
   provider before trusting it. The tool uses root SSH, port 22 by default,
   `~/.ssh/known_hosts` and `~/.ssh/id_ed25519`. To select a different key,
   append its path to each push or reset command. Keep it outside the repo.
3. On the development server, as root, opt this machine into previews for
   exactly one app. Use its manifest ID. Start with a fresh server if the app
   is already present in the marketplace package store.

```sh
printf '%s\n' sample > /etc/remote-app-preview
```

## 3. Push and install once

Back in the app clone, run the following command.

```sh
tools/dev push dev.example.com
```

Remote builds the web interface and server on the development machine.
Wait for the health checks. Open your test project and choose
**Project settings → Applications → Available → Install in project**.
The app is already in this build's catalog. For a global app, install it
in **Settings → Applications**. For the sample, run `/usr/local/bin/sample`
in the project terminal and check that it prints `First build`.

## 4. Try an update

Change `First build` to `Second build` in both files. Save and repeat.

```sh
tools/check
tools/dev push dev.example.com
```

Each push embeds a new temporary version. After the restart, refresh Remote,
start the app if stopped and verify the new output in the same project.
Check the installation status and retry any failed provisioning. A preview
uses the current files, including uncommitted edits. There is no hot reload.

The upload contains the pinned Core build tree and your app's compiled
programs, manifest, README, supported UI assets, skills and provisioning
files. Keep credentials and personal data out of those files. Preview JS
stays readable. The marketplace builds and signs release artifacts separately.
This preview cannot test public catalog discovery or signed upgrades.

## 5. Finish testing

Uninstall the app in every test scope while the preview is still running.
Then run `tools/dev reset dev.example.com` from the clone to rebuild the
same pinned Core without the app. Reset cannot restore a previous server
version or undo data migrations. Delete the preview marker on the server
when finished, or dispose of the machine. If a deployment fails, inspect
`journalctl -u remote.futrx` on the test server before retrying.

For your first submission, complete `CHANGELOG.md` and follow the
[submission instructions](../CONTRIBUTING.md#submit-a-version). After
your first release merges, switch to main and use `tools/release 1.0.1`
for your next patch. The same preview commands work on every release branch.
