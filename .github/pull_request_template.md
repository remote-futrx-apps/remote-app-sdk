## Change and version

Describe the user-visible change, the new version and any upgrade or removal steps.

## Access and data

List new host or container privileges, commands, downloads, network destinations,
credentials and stored data. Explain why the app needs them.

## Architecture and cleanup

- [ ] I followed the rules in `.development/guardrails/` and tested the affected layers.
- [ ] I listed resources created by provisioning, cleanup after partial installation, and retained project data.

## Rights and licenses

Identify any new third-party components, their licenses and the location of
their notices. Confirm you have permission to submit your changes under the
applicable terms.

## Release notes

- [ ] The release branch, manifest version and changelog heading agree.
- [ ] I described upgrade steps, compatibility and any data users should back up.

## Verification

- [ ] I ran `tools/check origin/main` after committing the changes.
- [ ] I documented installation, use, upgrade and removal in the package README.
- [ ] I listed manual checks, results and any gaps below.

## Reviewer checklist

- [ ] Check the source, dependencies, licenses and permissions against the description.
- [ ] Review authorization, secrets, pinned downloads and cleanup.
- [ ] Verify the checks passed for the current revision before approving it.
