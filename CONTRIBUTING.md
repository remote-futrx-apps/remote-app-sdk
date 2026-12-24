# Develop and release your app

1. Work in feature branches and merge them into `main` when you like. Nothing goes live.
2. Package changes that pass validation on `main` [submit automatically](#automatic-submission).
3. If the check finds problems, fix them and keep the same version for the next try.
4. When it passes and FutrX approves it, your app goes live in the marketplace.

Read the [SDK rules](.development/README.md) before you start.

## Build your app

Accept the repository invitation, then clone the repository.
The portal already created your app in `applications/`, so you don’t need `tools/start`.

Add at least one [capability](https://docs.remote.futrx.com/dev/installable-applications/).
A manifest alone cannot load. Put tests in the app’s `tests/` folder. In the app’s
README, explain how to install, use, update and remove it, and what happens to its data.
Also name the rights holder and any third-party code.

Never commit passwords, keys, customer data or project data, including in tests and logs.

## Check your work

Use Linux or WSL2 with Bash, Git, jq, tar, Go 1.25.13, Node 22 and npm.

```sh
git switch -c my-change
tools/check
git add applications
git commit -m "Describe the change"
git fetch origin main
tools/check origin/main
git push -u origin HEAD
```

The first check includes edits you haven’t committed. The second one compares your
commits with `main`. Both run your app’s code on your computer. Then open a pull
request into `main`, or merge it yourself. GitHub runs the same check on pull
requests and on `main`.

Each part of your app needs tests that cover at least 50% of its code and 80% of the
code you changed. The full rules are in the [SDK guide](.development/README.md).
To try the app on a real server first, use the [preview guide](.development/local-development.md).

## Automatic submission

Registered marketplace apps submit automatically by default. The bot can
commit version bumps to `main` and generate release notes. **FutrX sends
your app’s source code and scan results to Security Reviewer, an external
AI service.** Only merge code you have permission to share.

To [publish manually](#publish-a-release), commit the following in
`auto-submit.json` at the repository root before or with your package change.

```json
{"enabled": false}
```

Remove the file or set `enabled` to `true` to resume automatic submission.

After **Application validation** passes on a package change merged into
`main`, the bot keeps a new version you selected. If the manifest still has
the approved version or an older one, the bot increments the approved patch,
commits it and waits for validation again. The first submission uses the
manifest version. Choose minor and major versions yourself for features
and breaking changes. The bot tags the validated commit and publishes a
pre-release for review. FutrX still needs to approve it.

By default, changing only `auto-submit.json`, docs or tests does not trigger a
release. To submit an already merged first version now, commit
`{"enabled":true,"initialVersion":"1.0.0"}`. The version must match your
manifest. After the first approval the bot ignores this option.
The bot skips existing tags, manual drafts and pending pre-releases. If
review is pending, finish it before submitting more changes. When needed,
rerun the latest successful `main` push validation after review. Use manual
publishing if your branch rules block the bot's version commit.

## Publish a release

1. Set `version` in your app’s `application.json` and merge it into `main`.
2. In your app’s repository on GitHub, open **Releases** and select **Draft a new release**.
3. Create a tag named `v` plus the same number. For version `1.0.0`, use `v1.0.0`.
   Keep **Target** on `main`.
4. Write what changed. Include new access, new network addresses and anything users
   must do when they update.
5. Select **Publish release**.

**Publishing asks for a check. It does not put your app live.**

| What you see on GitHub | What it means |
| --- | --- |
| **Pre-release** | The check is running, or the release is waiting for FutrX |
| **Draft** | The check found something to fix. See the issue in your repository |
| **Latest** | This version is live |

The check builds your app from the tagged code, tests it on a temporary server and
looks for security problems. **FutrX sends your app’s source code and scan results
to Security Reviewer, an external AI service that checks apps
for security issues.** Only submit code you have permission to share with that service.

When a version is live, administrators can install or update it under
**Settings → Applications → Marketplace**.

## If something needs fixing

The bot turns your release back into a draft and lists the problems in one issue in
your repository. It updates that same issue on every try.

1. Fix the problems and merge them into `main`. **Keep the same version number.**
2. With automatic submission, wait for the fix to pass validation. The bot reuses
   the returned draft and regenerates its notes. For manual publishing, open
   the draft under **Releases** and select **Publish release** again. It uses
   the latest code from `main`.

You can do this as many times as you need. If you think a finding is wrong, say why in the issue.

## Choose a version

The number must be higher than the version that is **live**. Tries that didn’t go live
don’t count. Before your first version is live, keep `1.0.0`.

| Change | Live now | Next |
| --- | --- | --- |
| Fix | 1.0.0 | 1.0.1 |
| New feature | 1.0.0 | 1.1.0 |
| Change that breaks something | 1.0.0 | 2.0.0 |

A live version can’t change, so never move or delete its tag. To fix it, publish a higher version.

## Fix the live version while `main` is not ready

If `main` has unfinished work, start from the tag of the live version instead.

```sh
git fetch origin --tags
git switch -c fix-1.0.1 v1.0.0
```

Make the fix, set `version` to `1.0.1`, commit and push the branch. Draft release
`v1.0.1` and set **Target** to `fix-1.0.1`. After it goes live, merge the fix into `main`.
