# Environments, versions, accounts and logs

## Test sites

| Surface | Test | Deployed by Jenkins job |
| --- | --- | --- |
| Backend and web app | `https://testapi.arcsite.com` (web app under `/app/...`) | `arcsite-deploy-test-backend`, `arcsite-deploy-test-web` |
| Admin console | `https://admin-test.arcsite.com` | `arcsite-deploy-test-admin` |
| H5 customer pages | `https://h5test.arcsite.com`, API on `https://testapi.arcsiteapp.com` | `arcsite-deploy-test-h5` |
| Enterprise | `https://hq-test.arcsite.com` | `arcsite-deploy-test-enterprise` |
| Quote Assist | `https://quote-assist-test.arcsite.com` | `arcsite-deploy-test-quote-assist` |
| Proposal PDF and email rendering (`apps/server`) | no page of its own | `arcsite-deploy-test-node-server` |

All of them run `develop`, which differs from `master` in both directions. Something that works on test may depend on another branch, and a change merged only to `master` is not on test.

- **cloudservice:** a push to `develop` deploys the backend, and the admin console when `admin-frontend/` changed. Do not trigger those jobs again. Details are in cloudservice `docs/coding_standard/ci.md`.
- **arcsite_web:** each app has its own job, and pushing to `develop` alone deploys nothing. A change under `packages/` reaches a page only after that page's own app is redeployed. A Proposal template change usually needs `web`, `h5` and `node-server`.

## Which commit is running

Backend, workers, node server and web2, without signing in:

```bash
curl -s "https://deploy.arcsite.com/api/services/versions?environment=test" \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); v=d["versions"]; print({k: v.get(k) for k in ("arc_app","arc_worker_default","arc_nodejs_service","arc_web2")}, "in_flight:", d["in_flight"])'
```

Use `environment=prod` for production. Values are `<short sha>-<build time>`. Workers and `arc_app` roll separately, so wait until `in_flight` is empty and compare both when the change includes a task.

Static frontends:

- **web, H5, Enterprise, Quote Assist:** evaluate `window.__ARCSITE_VERSION__` on the page (`<short sha>-<build time>`).
- **Admin console:** the page shows only the package version. Look for a string the change added in the JavaScript the page loaded, or read the Jenkins build.

Jenkins, with the token from the login shell (fish on some machines, so the variables may be missing from Bash):

```bash
curl -s -g -u "$JENKINS_USER:$JENKINS_API_TOKEN" \
  "$JENKINS_URL/job/<JOB>/lastBuild/api/json?tree=number,building,result,actions[lastBuiltRevision[SHA1]]"
```

Then check that the running commit contains the change:

```bash
git fetch upstream
git merge-base --is-ancestor <CHANGE_SHA> <RUNNING_SHA> && echo contained
```

A change cherry-picked into `develop` has a different SHA there. Find it with `git log upstream/develop --grep <CHANGE_SHA>` when it was picked with `-x`, otherwise by title.

## Accounts

Never put these credentials in a report, a commit or a URL.

| Where | Source |
| --- | --- |
| Local admin console | cloudservice `AGENTS.md`, "Admin console" |
| Local web app and App | the seeded user in cloudservice `arcservice/apps/manage/management/commands/seed.py` |
| Test web app | `user`, `esign` and `payment` accounts in arcsite_web `e2e/web/utils/auth.utils.ts` |
| Test admin console, Enterprise, a specific company | the user's signed-in browser, or ask the user |

The daily Jenkins regression depends on the records listed in arcsite_web `e2e/web/README.md`. Read them, but do not edit or delete them.

A browser that is already signed in may hold an account another session created. Check which company it is before changing anything, do not sign it out, and use a separate browser context to test the signed-out state.

## Logs in Graylog

`https://graylog.arcsitedev.com` holds production and test logs for about two weeks. Prefer the Graylog MCP tools; they accept only a window ending now. Both environments share one index: add `source:arc-test` for test and `source:ip*` for production.

- **`Request Start`** carries the JSON body, **`Request End`** carries duration and user id. Join them by trace id. Multipart uploads have no body in the log.
- **Business failures** are `INFO` lines with `code=`, `message=` and `trace_id`, not errors. A search for `ERROR` or 500 misses them.
- **Paths** split on `/` and `.` but not on `_`. Search adjacent words, `"products update"`, and whole segments: `sign` does not find `sign_in_person`.
- **Celery task names** are a single token with their module path. Search for an argument value, or for the subject of a mail.
- **`image_name`** holds the version of the container that wrote the line, which proves what code served a request. Grouping a count by it compares before and after a release in one query.
- **`level`** is stdout or stderr, not severity.

Return counts and conclusions, not raw lines: bodies contain customer data.
