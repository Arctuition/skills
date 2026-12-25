# Browser: admin console, web, H5, Enterprise, Quote Assist

## Point the page at the right backend

Every dev server defaults to the deployed test backend, even when a local backend is running. `Admin console` and `web` print their proxy target at startup; the others do not, and every app sends relative URLs to `localhost` in dev mode, so the browser network list never shows which backend Vite forwarded to. Confirm a local target by watching the local `web` container's `Request Start` log.

| App | Start | Switch the backend |
| --- | --- | --- |
| Admin console | `bun run dev` in `admin-frontend/`, port 4000 | `VITE_API_TARGET` in the gitignored `admin-frontend/.env.development.local` (or shell env) |
| web | `pnpm dev:web`, port 3000 | `API_PATH` in the gitignored `apps/web/.env` (or shell env, which wins) |
| h5 | `pnpm dev:h5` | `API_PATH` in the gitignored `apps/h5/.env` (overrides shell env when the file exists) |
| quote-assist | `pnpm dev:quote-assist` | `QUOTE_ASSIST_API=<URL> pnpm dev:quote-assist` (shell env only; `.env` is ignored) |
| supplier-embed | `pnpm dev:supplier-embed`, port 5187 | `SUPPLIER_EMBED_API=<URL> pnpm dev:supplier-embed` (shell env only; `.env` is ignored) |
| Enterprise | `pnpm dev:enterprise` | the proxy in `apps/enterprise/vite.config.ts` is fixed to test; do not commit a change to it |

A new worktree has none of the gitignored files, so its page talks to test while the main checkout's page talks to localhost.

Before a deploy, build the app you changed, for example `APP_ENV=test pnpm --filter web build`. Some rules exist only in the build, such as `<Icon name>` needing a string literal, and pass `pnpm check`.

## Which page to open

- **Admin console:** right after signing in, "You do not have access" can be a stale permission state. Reload once before investigating roles.
- **H5 customer page:** open it from the Proposal with "View as Client". That is a read-only sales preview. The customer's own link records the first view and notifies the sales rep. The preview does not cover signing, charging, or mail.
- **Enterprise:** some web pages also render inside it with `?iframe_in_enterprise=1`, in a narrower frame. Check both when the page is shared.
- **Drawing canvas:** load the page with a full navigation, not a client-side route, or cross-origin isolation is missing and the canvas does not start.
- **Existing coverage:** for login, Drawing, Proposal, template and payment pages on test, `pnpm e2e --project=web -g '<NAME>'` in arcsite_web may already check the flow. It runs against the deployed version, not your checkout.

## Failures that belong to the tool

Check these before reporting a bug. An unchanged page showing the same symptom settles it.

| Symptom | Cause and what to do |
| --- | --- |
| Page stuck on "Loading", dialog will not close, popover offset, button looks disabled, screenshot times out | The in-app browser pane is hidden, so timers and animations stall. Show the pane, or use headless Playwright. |
| A field that saves on blur does not save | Setting the value by script does not move focus. Click and type with real input. |
| Tabs, Select or Collapsible ignore a scripted `click()` | Radix listens for pointer and keyboard events. Use a real click, or focus the option and press Enter. |
| Canvas or whole page fails with `ERR_BLOCKED_BY_CLIENT` | An old pane tab. Open a new tab; if it persists, use Playwright. |
| A click computed from `getBoundingClientRect` lands beside the target | The pane's screenshot frame can differ from CSS pixels. Click by element `ref`, or scale to the frame size the screenshot reports. |
| A download does nothing | The pane drops downloads started by the page. Check downloads with Playwright. |
| A request seems missing | The resource timing buffer fills up in dev mode. Read the network request list instead. |

## Playwright without the pane

For a clean, signed-out or repeatable run, write a throwaway `.cjs` script in a temporary directory and borrow arcsite_web's Playwright with the installed Chrome:

```js
const { chromium } = require('@playwright/test');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  const page = await browser.newPage();
  await page.goto('https://testapi.arcsite.com/login');
  console.log(await page.evaluate(() => window.__ARCSITE_VERSION__));
  await browser.close();
})();
```

```bash
NODE_PATH=<ARCSITE_WEB>/node_modules node <SCRIPT>.cjs
```

- "Executable doesn't exist" means Playwright was upgraded without its bundled browser. `channel: 'chrome'` avoids the download; drop it where Chrome is not installed but the bundled browser is, as in many cloud images. The repository's own config has no channel, so its specs need `pnpm exec playwright install chromium` first.
- A `pnpm` script can reinstall `node_modules` to match the lockfile before it runs. In a checkout other sessions share, run it from your own worktree.
- The default headless shell renders WebGL in software. Do not take canvas timings from it.

## What counts as evidence

The visible result after a reload, the request URL and payload from the network list, and a console without new errors. For layout, the widths listed in arcsite_web `AGENTS.md`, and dark mode where the page supports it.
