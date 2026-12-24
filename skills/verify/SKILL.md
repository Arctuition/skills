---
name: verify
description: Prove an ArcSite change works by driving the affected surface end to end (backend, admin console, web, H5, Enterprise, Knowledge Studio, iOS, email, or a finished release) and reporting evidence. Use after a change for "verify this change", "验证一下", "跑一下看看", "发 test 后验一下", or "上线后复核". Not for only launching an app, writing or debugging Playwright specs (e2e-testing), Android builds of arcsite_x (arcsite-x-android-verify), or code review.
---

# Verify

Show that the changed behavior works where a user meets it. Tests, lint and type checks come from the repository's `AGENTS.md`; they are the floor, not the verification this skill is about.

A request to verify covers reading, running things locally, and creating disposable data in local and test environments. It does not cover merging into `develop`, triggering a deployment, or writing to production. When the change is not deployed and the user did not ask for a deploy, verify it locally and say what that leaves open.

## Choose the surface

Pick by what the diff can break, not by which files are easiest to run. A change that crosses repositories is verified from the outermost surface, with the backend log as supporting evidence.

| Change | Drive | Read |
| --- | --- | --- |
| Endpoint, service, Celery task, migration | The request or task against a stack running this code, then the stored result | [backend.md](references/backend.md) |
| Admin console, web, H5, Enterprise, Quote Assist | The page in a browser, from the control the user clicks | [browser.md](references/browser.md) |
| Knowledge Studio content, compiler, resolver | A real job resolved through the published or draft layers | [knowledge-studio.md](references/knowledge-studio.md) |
| App: `arcsite_ios`, `arcsite_x` | The build on a simulator, emulator or device | [apps.md](references/apps.md) |
| Email content or delivery | A message sent to a mailbox you can open | [email.md](references/email.md) |
| Already merged and released | The running version, the changed path in production, logs since the release | [release.md](references/release.md) |

[environments.md](references/environments.md) lists the test sites, how to read which commit each one runs, where test accounts are kept, and how to query logs. Read it before touching anything deployed.

A frontend-only change does not need a deploy: every dev server proxies to the test backend by default. For the same reason, a local page proves nothing about a local backend change until its proxy target is switched.

## Rules for every surface

1. **Write down the expected result first.** Name the visible outcome of the change and one neighboring behavior that must stay the same. For a bug fix, replay the original failure.
2. **Prove which code answered.** Record the commit of the local checkout, or the running version of the deployed service. Read it again at the end: the test environment is shared, and another push can replace your version within minutes.
3. **Use the real path.** Go through the page, request or job a user would. A component test that mocks the API module, a hand-built dict passed to one engine, or a direct database edit skips the seams where these changes fail.
4. **Check the stored or delivered result, not just the response.** ArcSite endpoints report most business failures as HTTP 200 with `"result": "failed"` and a non-zero `code`. Reload the page, read the row, open the PDF or the mail.
5. **Do not trust an empty result.** Before concluding that a log line, request or error is absent, run the same query for something known to exist.
6. **Suspect the environment before the change.** Load an unchanged page or call an unchanged endpoint the same way. If that fails too, it is the tool, the network or a deploy in progress.
7. **Own your data.** Work on a copy or a record you created, name it so others can tell, and delete it afterward. Restore any setting, `.env` line, `launch.json` entry or simulator state you changed, and stop only the containers and servers you started. Production checks are read-only.
8. **Keep credentials out of output.** Use the account sources in [environments.md](references/environments.md) without repeating passwords, tokens, or signed customer links in the report.

## Local machine or cloud session

- **Works in both:** repository checks, anything reachable over public HTTPS, and headless Playwright. A cloud session also needs its network policy to allow the hosts.
- **Local machine only:** SSH to `arc-*` hosts, Jenkins (its token lives in the login shell), Graylog through the user's MCP server or signed-in browser, simulators and emulators, the shared Docker stack, and any page that relies on the user's signed-in browser.

When the needed surface is out of reach, verify the nearest one you can and report the gap. Do not describe it as verified.

## Report

Lead with whether the change works. Then give:

- the surface, environment and commit or version checked;
- each expected result with what was actually observed, including the unchanged neighbor;
- what was not verified, and which conclusions do not carry over to production. Test and production can use different third-party apps, settings, Knowledge Studio content and data volume;
- test data left behind, if any.

Send a screenshot when the result is visual. Report an unrelated defect found on the way as a follow-up instead of fixing it.
