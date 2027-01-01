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

# Nothing else is needed: the field alone makes a working app.
set_manifest '.futrxApp = {}'
tools/dev check
test "$(jq -r .name "$app/futrx-app/app.json")" = 'Sample One'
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

# It may not turn into a service on the developer's computer.
sed -i 's/"package": true/"package": false/' "$app/futrx-app/app.json"
if tools/check > "$tmp/output" 2>&1; then exit 1; fi
grep -q 'Keep "package": true' "$tmp/output"
sed -i 's/"package": false/"package": true/' "$app/futrx-app/app.json"

# Without the field the source stays, and the package leaves it out.
set_manifest 'del(.futrxApp)'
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
