---
name: jira-ticket-manager
description: Create, find, view, or update ArcSite Jira tickets through the Atlassian connector, with jira-cli as a fallback. Use for requests such as "show my open bugs" or "更新这个 ticket".
---

# Jira Ticket Manager

ArcSite tickets live in project `ARC` on `arcsite.atlassian.net`; use another project only when the user names one. Use the Atlassian connector's Jira tools when the session has them, passing `arcsite.atlassian.net` as `cloudId`. Without the connector, use [jira-cli](#jira-cli-fallback). Do not reconfigure authentication automatically.

## Ticket conventions

Lead with the problem, impact, and desired outcome. Include technical constraints, reproduction details, and implementation decisions when they help the assignee; do not invent metrics or prescribe an unrequested solution.

For new tickets:
- Choose Epic, Story, Bug, or A/B Test according to the request.
- ARC requires a component and a description on every ticket. Select a component from the table below, unless the user supplied one.
- Move the created ticket to the Backlog status unless another status was requested. If the transition fails, report the created key and actual status; do not create a duplicate.

| Component | Scope |
|---|---|
| API | Public endpoints and external integrations |
| Projects | Project features and workflows |
| Proposals | Proposal features and workflows |
| Backend | Server services, databases, caching, backend performance |
| Regression | Defects and regressions |
| AI | AI features and automation |

Use the affected feature and known cause to resolve overlaps. ARC has many more components (for example Integration, Payments, Enterprise, Export, Internal tools); use one when the work clearly belongs to it. Check names with the connector's `listJiraProjectComponents` (through `discover`/`executeRead`) or Jira's rejection message instead of guessing, and do not silently substitute a different work type.

## Create

```text
createJiraIssue
  cloudId: arcsite.atlassian.net
  projectKey: ARC
  issueType: <TYPE>
  summary: <SUMMARY>
  description: <MARKDOWN_DESCRIPTION>
  fields: [{"id": "components", "value": [{"name": "<COMPONENT>"}]}]
```

Optional: `parent` for an Epic, `assignee`, `priority`, `labels`. Do not set unrelated fields by default.

If the new ticket is not already in Backlog, call `transitionJiraIssue` with `targetStatus: {"name": "Backlog"}`. Backlog is a workflow status here; `assignToBacklog` moves sprint membership and does not change the status. The transition returns the status the ticket landed in.

## Find and view

Use `searchJiraIssuesUsingJql`. For "my open tickets", default to the current user and unfinished statuses:

```text
assignee = currentUser() AND statusCategory != Done ORDER BY updated DESC
```

Add `issuetype`, `component`, `updated >= -7d` or other JQL as requested. Results are paged: follow `nextPageToken` when more are needed, and disclose when the answer covers only one page. Use `getJiraIssue` for one ticket (`view: "evidence"` for its description and links) and `listJiraIssueComments` for its discussion.

## Update

Read the existing ticket first. Preserve unrelated fields and useful description content; append, refine, or replace according to the requested change.

- `editJiraIssue` sets every field it receives: for labels and components, send the full resulting list, not only the addition.
- A description read back as HTML (media, panels, mentions) is written back with `contentFormat: "html"`, or that content is lost.
- Change status with `transitionJiraIssue` and `targetStatus`.

Verify the resulting ticket and return its key, URL, and any incomplete operation. Creating or editing a ticket does not imply posting comments or opening the browser.

## jira-cli fallback

Check `command -v jira` and authenticated access with `jira me` before network calls; its configured project is ARC. If `jira me` asks for an API token that is set only in the user's login shell configuration, load it without printing it, for example `export JIRA_API_TOKEN="$(fish -c 'printf %s $JIRA_API_TOKEN')"`. Write multiline descriptions to a temporary file and quote user text as shell data.

```bash
jira issue create -t "<TYPE>" -s "<SUMMARY>" -C "<COMPONENT>" \
  --template "<DESCRIPTION_FILE>" --no-input --raw
jira issue move "<ISSUE_KEY>" "Backlog"
jira issue list -q 'assignee = currentUser() AND statusCategory != Done' --plain
jira issue view "<ISSUE_KEY>"
jira issue edit "<ISSUE_KEY>" -s "<SUMMARY>" --no-input
jira issue edit "<ISSUE_KEY>" --no-input < "<DESCRIPTION_FILE>"
```

Read the issue key from the create command's JSON. Unlike the connector, `-l` appends labels while `-C` replaces components. Use `--paginate "<OFFSET>:<LIMIT>"` for more list results and `jira issue edit --help` for other fields.
