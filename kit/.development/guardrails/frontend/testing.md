# Testing a UI feature

Mirror each tested module under the application's `tests/ui/scripts/` directory.
For example, test `ui/scripts/shell/api.js` in `tests/ui/scripts/shell/api.test.mjs`
and import it from `../../../../ui/scripts/shell/api.js`. The entry test belongs at
`tests/ui/scripts/main.test.mjs`. Use Node's test runner and inject the smallest
required slice of the public extension API.

For unit tests that need a DOM, import `mountDOM` from the shared
[jsdom helper](../tests/dom.mjs). Call `const { host, resize } = mountDOM(t)`
with the Node test context. Each test gets a fresh document and the helper
restores globals during cleanup. Call `resize(width, height)` to notify
resize observers. Run `tools/marketplace architecture <id>` once to install
the shared dependencies before running these tests directly.

The full check enforces [UI coverage](../coverage.md). Each new or changed
script contributes to the changed-line total. Node measures code it runs
directly. Keep browser interactions in Chromium and exercise the underlying
logic in unit tests too.

Browser tests belong at `tests/ui/browser.test.mjs` or
`tests/ui/<feature>.browser.test.mjs`. Keep harness modules at
`tests/ui/support/<name>.mjs`. Importing Playwright or Puppeteer from a unit
test fails the architecture check. The PR and release workflows install
Chromium and enable browser tests for applications they validate.
Terminal's browser test gets its server URL from the Go test harness. The
standalone Node pass skips that same file because it has no server URL.

From the app repository run the following in a disposable environment.

```sh
npm install --ignore-scripts --no-save --package-lock=false playwright@1.62.1
node_modules/.bin/playwright install --with-deps chromium
FUTRX_BROWSER_TEST=1 tools/check
```

Test installation, restart, upgrades and removal in a disposable project.
