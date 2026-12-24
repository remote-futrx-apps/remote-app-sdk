# Develop and release your app

1. Work in feature branches and merge them into `main` when you like. Nothing goes live.
2. When a version is ready, publish a release on GitHub. This only asks FutrX to check it.
3. If the check finds problems, fix them and publish the same release again with the same number.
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
2. Open the draft under **Releases** and select **Publish release** again. It uses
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
