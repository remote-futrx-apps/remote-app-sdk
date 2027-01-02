#!/usr/bin/env bash
# Real pinned Core, template, compiler and catalog: turn a FutrX app on, change it, turn it off and on again.
set -euo pipefail
cd "$(dirname "$0")/../../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/remote-app-sample"
git ls-files -z --cached --others --exclude-standard | tar --null -T - -cf - | tar -C "$tmp/remote-app-sample" -xf -
cd "$tmp/remote-app-sample"
git init -q
git remote add origin https://github.com/remote-futrx-apps/remote-app-sample.git
# CI sets the name of the repository it runs for, and the tools read it first.
export GITHUB_REPOSITORY=remote-futrx-apps/remote-app-sample
commit() { git add -A && git -c user.name=Fixture -c user.email=fixture@localhost commit -q --allow-empty -m "$1"; }
commit 'Blank starter'
tools/start sample 'Sample <One>' 'Keeps "every" record'
app=applications/s/sample
set_manifest() { jq "$1" "$app/application.json" > "$tmp/manifest" && cp "$tmp/manifest" "$app/application.json"; }
members() { unzip -Z1 "dist/sample@1.0.0-linux-$1.zip" | sort; }

# The starter's own rules for a name, a sentence and an icon, without making one each time.
mkdir -p "$tmp/core/templates/futrx-app" "$tmp/app"
cat > "$tmp/core/templates/futrx-app/new-app.mjs" <<'JS'
// Stands in for the starter of --package.
import { mkdirSync, writeFileSync } from "node:fs";
import { parseArgs } from "node:util";
const option = { type: "string" };
const { values, positionals } = parseArgs({ allowPositionals: true, options: { about: option, icon: option, folder: option, package: { type: "boolean" } } });
mkdirSync(`${values.folder}/.data`, { recursive: true });
writeFileSync(`${values.folder}/app`, "");
writeFileSync(`${values.folder}/app.json`, JSON.stringify({ name: positionals.join(" "), about: values.about, icon: values.icon, package: true }));
JS
create() { # name, description, icon
    rm -rf "$tmp/app/futrx-app"
    jq -n --arg name "$1" --arg about "$2" --arg icon "$3" '{id: "sample", futrxApp: {}, scopes: ["project"], name: $name, description: $about, icon: $icon}' > "$tmp/app/application.json"
    tools/futrx-app create "$tmp/app" "$tmp/core" > /dev/null
}
made() { jq -r "$1" "$tmp/app/futrx-app/app.json"; }
for pair in cache=database disk=hard-drive memory=memory-stick chef-hat=chef-hat 'Not an icon=sparkles'; do
    create Sample '-starts with a dash' "${pair%%=*}"
    test "$(made .icon)" = "${pair#*=}"
    test "$(made .about)" = '-starts with a dash'
done
emoji=$(printf '😀%.0s' {1..200})
letters=$(printf '𝐀%.0s' {1..40})
create "a$letters" "a$emoji" sparkles
made '[.name, .about] | map(test("^a(😀|𝐀)+$"))| all' | grep -qx true
test "$(made '.name | length')" = 30
test "$(made '.about | length')" = 150 # One letter and 149 emoji that count twice.
test -z "$(ls -A dist)"

for pair in 'Cafés=Cafés' 'हिन्दी Notes=sample' 'وصفات=sample'; do
    create "${pair%%=*}" 'about' sparkles
    test "$(made .name)" = "${pair#*=}"
done

# An app that Core refuses is not created.
rm -rf "$tmp/app/futrx-app"
for change in '.futrxApp = false' '.web = {}' '.scopes = ["global"]'; do
    jq '.futrxApp = {} | .scopes = ["project"] | del(.web) | '"$change" "$tmp/app/application.json" > "$tmp/manifest"
    mkdir -p "$tmp/refused" && cp "$tmp/manifest" "$tmp/refused/application.json"
    if tools/futrx-app create "$tmp/refused" "$tmp/core" > "$tmp/output" 2>&1; then exit 1; fi
    test ! -e "$tmp/refused/futrx-app"
done
create Sample about sparkles

# What another branch or a stopped attempt left behind does not get in the way, and saved data stays.
rm "$tmp/app/futrx-app/app" "$tmp/app/futrx-app/app.json"
mkdir -p "$tmp/app/futrx-app/"{bin,frontend/dist}
echo saved > "$tmp/app/futrx-app/.data/app.db"
echo old > "$tmp/app/futrx-app/bin/app"
tools/futrx-app create "$tmp/app" "$tmp/core" > /dev/null
test "$(cat "$tmp/app/futrx-app/.data/app.db")" = saved
test ! -e "$tmp/app/futrx-app/bin"
# Nor does a failure while clearing it touch the saved data.
rm "$tmp/app/futrx-app/app.json" "$tmp/app/futrx-app/app"
mkdir -p "$tmp/app/futrx-app/bin" "$tmp/commands"
printf '#!/bin/sh\ncase "$*" in *futrx-app/bin*) exit 1 ;; esac\nexec %s "$@"\n' "$(command -v rm)" > "$tmp/commands/rm"
chmod +x "$tmp/commands/rm"
if PATH="$tmp/commands:$PATH" tools/futrx-app create "$tmp/app" "$tmp/core" > /dev/null 2>&1; then exit 1; fi
test "$(cat "$tmp/app/futrx-app/.data/app.db")" = saved
tools/futrx-app create "$tmp/app" "$tmp/core" > /dev/null
test "$(cat "$tmp/app/futrx-app/.data/app.db")" = saved
# Source is never replaced.
rm "$tmp/app/futrx-app/app.json"
echo mine > "$tmp/app/futrx-app/notes.txt"
if tools/futrx-app create "$tmp/app" "$tmp/core" > "$tmp/output" 2>&1; then exit 1; fi
grep -q 'is incomplete' "$tmp/output"
test "$(cat "$tmp/app/futrx-app/notes.txt")" = mine

# Nothing else is needed: the field alone makes a working app.
set_manifest '.futrxApp = {}'
tools/dev check
test "$(jq -r .name "$app/futrx-app/app.json")" = 'Sample One'
# Verify the packaged client exists in the pinned Core and exposes both call styles.
node --input-type=module - "$app" <<'JS'
import assert from "node:assert/strict";
const { remote } = await import("./" + process.argv[2] + "/futrx-app/frontend/src/core/transport/request.ts");
assert.equal(typeof remote.backend.call, "function");
assert.equal(typeof remote.backend.fetch, "function");
assert.equal(remote.backend.url("reports/latest"), "/_remote/backend/reports/latest");
JS
commit 'Starter'
if git ls-files | grep -E '/(node_modules|dist|bin|\.data)/'; then echo 'Committed generated files' >&2; exit 1; fi

# Later builds use the developer's files.
sed -i 's/"color": "#2453ea"/"color": "#0a7d55"/' "$app/futrx-app/app.json"
echo '// Edited by the developer.' >> "$app/futrx-app/backend/cmd/app/main.go"
echo 'private' > "$app/futrx-app/.data/app.db"
tools/check
tools/build
git diff --name-only > "$tmp/changed"
grep -q backend/cmd/app/main.go "$tmp/changed"
for arch in amd64 arm64; do
    members "$arch" > "$tmp/members"
    for file in bin/futrx-app futrx-app/app.json futrx-app/frontend/dist/{index.html,build.txt,sw.js,manifest.webmanifest}; do
        grep -qx "sample/$file" "$tmp/members" || { echo "Missing $file" >&2; exit 1; }
    done
    if grep '^sample/futrx-app/' "$tmp/members" | grep -Ev '^sample/futrx-app/(app\.json$|frontend/dist/)'; then
        echo 'Packaged more than the built app' >&2
        exit 1
    fi
    unzip -p "dist/sample@1.0.0-linux-$arch.zip" sample/futrx-app/app.json | grep -q '#0a7d55'
    unzip -p "dist/sample@1.0.0-linux-$arch.zip" sample/bin/futrx-app > "$tmp/$arch"
done
! cmp -s "$tmp/amd64" "$tmp/arm64" || exit 1

# Without the app's own .gitignore, its generated and private files could be committed.
git add -f "$app/futrx-app/.data/app.db" "$app/futrx-app/frontend/node_modules"
echo 'changed since' > "$app/futrx-app/.data/app.db"
if tools/check --layout-only > "$tmp/output" 2>&1; then exit 1; fi
# The command it suggests works, and keeps the files.
eval "$(grep '^  git rm' "$tmp/output")"
test "$(cat "$app/futrx-app/.data/app.db")" = 'changed since'
tools/check --layout-only

# It may not turn into a service on the developer's computer.
sed -i 's/"package": true/"package": false/' "$app/futrx-app/app.json"
if tools/check > "$tmp/output" 2>&1; then exit 1; fi
grep -q 'Keep "package": true' "$tmp/output"
sed -i 's/"package": false/"package": true/' "$app/futrx-app/app.json"

# Without a value the source stays, and the package leaves it out.
set_manifest '.futrxApp = null'
mkdir -p "$app/backend/container/cmd/sample" "$app/tests/backend/container/cmd/sample"
printf 'package main\n\nimport "fmt"\n\nfunc main() {\n\tfmt.Println("ok")\n}\n' > "$app/backend/container/cmd/sample/main.go"
printf 'package main\n\nfunc Example() {\n\tmain()\n\t// Output: ok\n}\n' > "$app/tests/backend/container/cmd/sample/main_test.go"
tools/check
tools/build
members amd64 > "$tmp/members"
if grep futrx-app "$tmp/members"; then echo 'Packaged a disabled FutrX app' >&2; exit 1; fi

# Both programs together, with the earlier edits.
set_manifest '.futrxApp = {}'
cat > "$app/tests/catalog_test.go" <<'GO'
package tests

import (
	"testing"

	"github.com/futrx-com/remote.futrx.com/pkg/applicationtest"
)

func TestCatalog(t *testing.T) {
	applicationtest.Registry(t)
}
GO
tools/dev check
tools/check
tools/build
members amd64 > "$tmp/members"
grep -qx sample/bin/futrx-app "$tmp/members"
grep -qx sample/bin/container/sample "$tmp/members"
unzip -p dist/sample@1.0.0-linux-amd64.zip sample/futrx-app/app.json | grep -q '#0a7d55'
echo 'Created, edited, packaged, turned off and restored'
