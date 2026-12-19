# Develop and release your app

Read the [shared SDK rules](.development/README.md) before editing. A failed check rejects the submission. Push fixes to the same PR and request another review.

## First version

Accept the repository invitation and use the portal’s clone command.
If you cloned the default branch, run `git fetch origin` then
`git switch release/1.0.0`. Keep that version throughout the first review.
The portal already ran the setup step. Running `tools/start` again fails
because your application already exists.

Build at least one [capability](https://docs.remote.futrx.com/dev/installable-applications/).
A manifest alone cannot load. Add tests in the package’s `tests/` folder
and explain installation, use, upgrade, data retention and removal in
its README. Record the rights holder and dependencies. Keep project data,
credentials and customer information out of source, tests and logs.

## Submit a version

Replace the placeholder below the matching heading in `CHANGELOG.md` with
user-visible changes, migration requirements and breaking changes. Run
these commands from the repository root on your release branch.

```sh
tools/check
git add applications CHANGELOG.md
git diff --cached
git commit -m "Describe the user-visible change"
git fetch origin main --tags
tools/check origin/main
git push -u origin HEAD
```

Open **Pull requests → New pull request** in this private repository.
Select `main` as base and your release branch as compare. Complete the
checklist, including test results and any access changes. Keep one open
pull request per version. Successful checks still require FutrX review.

## Respond to review

If checks fail, open the linked run and review the annotations. For
**Request changes**, address the comments on the same branch and keep
the version. Commit your fixes, run `git fetch origin main --tags` and
`tools/check origin/main`, then `git push`. Reply with how you verified
each fix and request another review. The same PR receives updated results.
If the PR was closed, ask the reviewer whether to reopen it before restarting.
If a push failed because the branch exists, fetch and inspect that branch.
Never force-push over a teammate’s changes.

## Start the next version

Wait for the previous release to merge and confirm its publication status
with FutrX. Choose a new number that describes the change.

| Starting at 1.0.0 | Example | Command |
| --- | --- | --- |
| Compatible fix | 1.0.1 | `tools/release 1.0.1` |
| Compatible feature | 1.1.0 | `tools/release 1.1.0` |
| Breaking change | 2.0.0 | `tools/release 2.0.0` |

```sh
git switch main
git pull --ff-only origin main
tools/release 1.0.1
```

Run the helper before editing. It fetches origin, checks for conflicts,
creates a local branch from the latest remote main, updates `application.json`
and adds a changelog heading. Review `git diff`, edit the notes and implement
the change. Repeat [Submit a version](#submit-a-version). The helper leaves
committing and pushing to you.

If you already started this version, switch back with `git switch release/1.0.1`.
To fix a published version, ship a newer patch and explain the recovery
steps. Preserve the app ID, old notes, branches under review and release tags.

## Publication

FutrX reviews the exact commit, builds and tests the packages, then signs
and publishes approved releases. A merge alone does not put an app on servers.
Do not upload archives, create a GitHub Release or store signing keys here.
After publication, administrators can add or update the app under
**Settings → Applications → Marketplace**. Verify the installed version.

## Check the package

Use Linux with Bash, Git, jq, tar, Go 1.25.13, Node 22 and npm. The check
downloads pinned public tooling and Remote core, runs in a temporary directory
and executes application tests. Only run code you trust locally.

```sh
tools/check
git fetch origin main --tags
tools/check origin/main
```

The first command includes local edits. Commit before the second check to
compare the proposed version with main. The checks run the catalog loader,
architecture rules, Go vet and tests, Node tests and coverage. Each applicable
layer needs 50% overall and 80% changed coverage. CI also runs Chromium tests
for packages with a browser test suite.

## Review a submission

Look at the current commit and check the package against the PR checklist.
Use GitHub's **Request changes** for blockers. Cite the file and line,
describe the impact, and state how the author can verify a fix. For example,
ask for a checksum on a new download and a test that rejects a mismatch.
Authors can reply in that thread and push fixes to the same branch.

Validation runs with read access. A separate workflow updates a single PR
comment with the result. A passing check still requires human review under
this process. Code owners and review comments are advisory unless the repository
has an enforced review rule. No workflow in this repository publishes releases.
