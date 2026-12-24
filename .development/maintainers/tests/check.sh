#!/usr/bin/env bash
# Exercise the version rules of tools/check. Needs no network: the catalog is
# simulated and the Core download is blocked, so every run stops there.
set -euo pipefail
cd "$(dirname "$0")/../../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/app/tools" "$tmp/app/.development" "$tmp/bin"
cp tools/{check,start,marketplace} "$tmp/app/tools/"
cp -r .development/guardrails .development/core.sha "$tmp/app/.development/"
cat > "$tmp/bin/curl" <<'STUB'
#!/usr/bin/env bash
[[ -f $LIVE ]] || exit 6
cat "$LIVE"
STUB
chmod +x "$tmp/bin/curl"
export PATH="$tmp/bin:$PATH" LIVE="$tmp/catalog" GITHUB_REPOSITORY=example/remote-app-demo
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.$tmp/blocked/.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/
unset GITHUB_HEAD_REF
cd "$tmp/app"
git init -q -b main
git config user.name Fixture
git config user.email fixture@example.invalid
git add -f tools .development
git commit -qm 'Empty template'
tools/start demo Demo 'Manage projects' > /dev/null
file=applications/d/demo/application.json
git add applications
git commit -qm 'First version'
version() { jq --arg v "$1" '.version = $v' "$file" > "$tmp/manifest" && cp "$tmp/manifest" "$file" && git commit -qam "Set $1"; }
live() { jq -n --arg v "$1" '{payload: ({apps: [{id: "other", version: "9.0.0"}, {id: "demo", version: $v}]} | @base64)}' > "$LIVE"; }
run() { if tools/check "$@" > "$tmp/output" 2>&1; then echo 'Expected the blocked download to fail' >&2; exit 1; fi; }
show() { cat "$tmp/output" >&2; echo "$*" >&2; exit 1; }
# Reaching the Core download means every rule before it accepted the app.
accepts() {
    run "$@"
    grep -Fq "$tmp/blocked/" "$tmp/output" || show 'Stopped before the Core download'
    if grep -Fq 'Validation failed' "$tmp/output"; then show 'Unexpected failure'; fi
}
quiet() { accepts "$@"; if grep -Fq 'Note:' "$tmp/output"; then show 'Unexpected note'; fi; }
noted() { accepts "$@"; grep -Fq "Note: demo $live is live." "$tmp/output" || show 'Expected a note'; }

quiet                       # Offline
quiet main                  # Same version as the comparison commit
git tag demo@1.0.0
git switch -qc release/7.0.0
quiet main                  # Branch names and old tags do not matter
echo 'not a catalog' > "$LIVE"
quiet
echo '{}' > "$LIVE"
quiet
live=1.0.0; live "$live"
noted
grep -q 'Automatic submission' "$tmp/output" || show 'Expected automatic patch notice by default'
echo '{"enabled":true}' > auto-submit.json
noted
grep -q 'Automatic submission' "$tmp/output" || show 'Expected automatic patch notice'
echo '{"enabled":"true"}' > auto-submit.json
run
grep -q 'Validation failed: .*auto-submit.json' "$tmp/output" || show 'Expected invalid submission setting warning'
echo '{"enabled":false}' > auto-submit.json
noted
grep -q 'Set a higher version' "$tmp/output" || show 'Expected manual version notice'
noted main
version 1.0.1; quiet
version 1.9.0; live=1.10.0; live "$live"; noted
version 1.10.1; quiet
for bad in 1.0 01.0.0 1.0.0-beta v1.0.0 '../1'; do
    version "$bad"
    run
    grep -Fq 'Use a numeric MAJOR.MINOR.PATCH version.' "$tmp/output" || show "Accepted $bad"
done
echo 'Version tests passed'
