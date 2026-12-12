---
name: sentry-issue-resolver
description: Diagnose or fix Sentry errors from an issue URL or ID, live events, and affected source code.
---

# Sentry Issue Resolver

Establish the failure from live event evidence, then trace it through the relevant source. An analysis request ends with findings and a proposed fix; implement when the user requests a fix. Do not change Sentry issue status without authorization.

## Obtain evidence

Resolve the organization and issue from the supplied URL, preserving the host for self-hosted installations. ArcSite's organization is `arcsite` on `https://sentry.io` (`arcsite.sentry.io` links, connector region `https://us.sentry.io`), so a bare issue ID belongs there.

Prefer an authenticated Sentry connector, such as the MCP server of the official Sentry plugin, for issue details, event lists, breadcrumbs and searches. Its issue details give lifetime counts, while its issue search counts only the searched period. Its event carries the request's method and URL and the variables of the top in-app frame only. Use the REST API below when no connector is available, or when the diagnosis needs what the connector leaves out: the request body or headers, variables of other frames, or values it truncates.

For REST, check prerequisites without displaying credentials:

```bash
command -v curl
test -n "$SENTRY_AUTH_TOKEN"
```

If the token is set only in the user's login shell configuration, load it into the variable without printing it, for example `export SENTRY_AUTH_TOKEN="$(fish -c 'printf %s $SENTRY_AUTH_TOKEN')"`. If it is not configured anywhere, explain how to configure it without asking the user to paste the token into chat. Do not log authorization headers.

Set `SENTRY_BASE_URL` to the supplied installation's base URL, including the scheme and any path prefix, without a trailing slash (for hosted Sentry, `https://sentry.io`). List issue events and retrieve a relevant full event:

```bash
SENTRY_BASE_URL="<SENTRY_BASE_URL>"
curl --fail-with-body --silent --show-error \
  "$SENTRY_BASE_URL/api/0/organizations/<ORG_SLUG>/issues/<ISSUE_ID>/events/" \
  -H "Authorization: Bearer $SENTRY_AUTH_TOKEN"

curl --fail-with-body --silent --show-error \
  "$SENTRY_BASE_URL/api/0/organizations/<ORG_SLUG>/issues/<ISSUE_ID>/events/<EVENT_ID>/" \
  -H "Authorization: Bearer $SENTRY_AUTH_TOKEN"
```

Honor any requested event, environment, or time window. Use additional events or pagination when needed to establish a pattern; do not infer frequency or affected-user counts from a single sample.

Inspect the actual response schema. In issue-event REST responses, exception data is under `entries[]` where `type == "exception"`; do not assume the SDK's top-level `exception.values` shape. For a saved response:

```bash
jq '.entries[] | select(.type == "exception") | .data.values[] |
  {type, value, frames: .stacktrace.frames}' "<EVENT_JSON>"
```

Keep event ID/time, release, environment, transaction, breadcrumbs, and relevant request context with the stack trace. Share only the contextual fields needed to explain the failure.

## Diagnose and fix

- Compare the event's deployed release with the inspected source. A merged fix may not have reached the affected worker or frontend release.
- Follow application frames and callers to establish the triggering input or state. Inspect the frame data instead of assuming the first frame is the throw site.
- Separate confirmed evidence from hypotheses and state what would distinguish competing explanations.
- If two fixes sharing the same premise fail the same verification, state that premise and test it directly before trying another fix based on it. Choose an observation that would differ if the premise were false, and use the result to reassess the cause.
- For a requested fix, preserve existing contracts, make the smallest supported change, and run proportionate validation. Distinguish local verification from deployment or production recovery.

Report the failure, trigger and impact, cause with code locations, and the fix or next diagnostic step. Avoid filling a fixed report template or manufacturing a second solution.

## API references

Consult these when adapting an API call:
- [List an issue's events](https://docs.sentry.io/api/events/list-an-issues-events/)
- [Retrieve an issue event](https://docs.sentry.io/api/events/retrieve-an-issue-event/)
