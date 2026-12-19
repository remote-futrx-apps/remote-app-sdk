#!/usr/bin/env bash
# Real pinned Core, compiler and catalog. Only server transport is simulated.
set -euo pipefail
cd "$(dirname "$0")/../../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export PREVIEW_TEST=$tmp
mkdir "$tmp/checkout" "$tmp/bin"
git ls-files -z | tar --null -T - -cf - | tar -C "$tmp/checkout" -xf -
cd "$tmp/checkout"
git init -q
git remote add origin https://github.com/remote-futrx-apps/remote-app-sample.git
git -c user.name=Fixture -c user.email=fixture@localhost commit -q --allow-empty -m 'Blank starter'
tools/start sample Sample 'Show the current revision'
app=applications/s/sample
src=$app/backend/container/cmd/sample
mkdir -p "$src"
cat > "$src/main.go" <<'GO'
package main

import "fmt"

func main() {
	fmt.Println("First build")
}
GO
tests=$app/tests/backend/container/cmd/sample
mkdir -p "$tests"
cat > "$tests/main_test.go" <<'GO'
package main

func Example() {
	main()
	// Output: First build
}
GO
GITHUB_REPOSITORY=remote-apps/remote-app-sample tools/check
git remote remove origin
tools/build
git remote add origin https://github.com/remote-futrx-apps/remote-app-sample.git
for arch in amd64 arm64; do
    zip="dist/sample@1.0.0-linux-$arch.zip"
    unzip -Z1 "$zip" | sort > "$tmp/members"
    printf '%s\n' sample/README.md sample/application.json sample/bin/container/sample | diff -u - "$tmp/members"
    unzip -p "$zip" sample/bin/container/sample > "$tmp/$arch"
done
! cmp -s "$tmp/amd64" "$tmp/arm64" || exit 1
chmod +x "$tmp/$(go env GOARCH)"
test "$("$tmp/$(go env GOARCH)")" = 'First build'
cp "$app/application.json" "$tmp/original"
mkdir -p "$tmp/home/.ssh"
touch "$tmp/home/.ssh/"{known_hosts,id_ed25519}
# Preserve Go and npm caches in a test HOME.
export GOPATH=$(go env GOPATH) GOCACHE=$(go env GOCACHE) npm_config_cache=$(npm config get cache)
export HOME=$tmp/home
cat > "$tmp/bin/ssh" <<'STUB'
#!/usr/bin/env bash
set -eu
case "$*" in
    *"bash -se -- sample")
        cat > "$PREVIEW_TEST/preflight"
        grep -q /etc/remote-app-preview "$PREVIEW_TEST/preflight"
        [[ ! -e $PREVIEW_TEST/blocked ]]
        uname -sm ;;
    *' mktemp '*) echo /tmp/remote-futrx-local.test.tar.gz ;;
    *' bash -s -- '*) bash -n ;;
    *) exit 1 ;;
esac
STUB
cat > "$tmp/bin/scp" <<'STUB'
#!/usr/bin/env bash
set -eu
cp "${@: -2:1}" "$PREVIEW_TEST/candidate.tar.gz"
STUB
echo -e '#!/bin/sh\necho "192.0.2.1 STREAM dev.example.com"' > "$tmp/bin/getent"
echo -e '#!/bin/sh\ntest "$*" = "-fsS --max-time 20 https://dev.example.com/"' > "$tmp/bin/curl"
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"
touch "$tmp/blocked"
if tools/dev push dev.example.com; then exit 1; fi
test -f "$tmp/preflight"
test ! -e "$tmp/candidate.tar.gz"
rm "$tmp/blocked"
check_push(){
    tools/dev push dev.example.com
    local snapshot=$tmp/candidate.tar.gz
    tar -tzf "$snapshot" > "$tmp/list"
    grep -qx 'applications/sample/._remote-binaries' "$tmp/list"
    if grep -Eq '^applications/sample/(backend/|tests/)|^backend/cmd/app-preview/|^connection$|id_ed25519' "$tmp/list"; then exit 1; fi
    tar -xOzf "$snapshot" applications/sample/bin/container/sample > "$tmp/sample"
    chmod +x "$tmp/sample"
    test "$("$tmp/sample")" = "$1"
    cmp "$tmp/original" "$app/application.json"
    tar -xOzf "$snapshot" applications/sample/application.json | jq -er .version > "$tmp/revision"
    grep -q '^1\.0\.0-dev\.' "$tmp/revision"
}
check_push 'First build'
cp "$tmp/revision" "$tmp/first"
sed -i 's/First build/Second build/' "$src/main.go" "$tests/main_test.go"
check_push 'Second build'
! cmp -s "$tmp/first" "$tmp/revision" || exit 1
tools/dev reset dev.example.com
tar -tzf "$tmp/candidate.tar.gz" > "$tmp/list"
if grep -q '^applications/sample/' "$tmp/list"; then exit 1; fi
echo 'Verified first upload, updated command, temporary version and reset'
