# ArcSite Skills

Skills for day-to-day engineering work at ArcSite. Each skill lives under `skills/<name>/` with a discoverable `SKILL.md`.

## Use

Install the skill folders in your agent's skills directory, or use `bash scripts/copy-skills.sh` to copy them into `~/.agents/skills`. The copy script merges files; it does not remove files retired from this repository.

Prerequisites depend on the workflow: authenticated `gh` for GitHub, the Atlassian connector or a configured `jira-cli` for Jira, and a Sentry connector (the official Sentry plugin) or `SENTRY_AUTH_TOKEN` for Sentry. Skills check the relevant access before network operations.

## Skills

- [adaptive-explainer](skills/adaptive-explainer/SKILL.md) — Pick the clearest sufficient explanation form, from prose and tables to a self-contained HTML explainer or a short video, with tool selection matched to the visuals and reuse needs.
- [jira-ticket-manager](skills/jira-ticket-manager/SKILL.md) — Create, search, view, and update tickets through the Atlassian connector (jira-cli as fallback) with ArcSite component and Backlog defaults.
- [last30days](skills/last30days/SKILL.md) — Synthesize recent community discussion with dated sources and explicit coverage limits.
- [pr-code-review](skills/pr-code-review/SKILL.md) — Review PR correctness, excessive defenses and abstractions, abstraction leaks, project conventions, and test value; publish verified findings as COMMENT by default, with read-only and draft exceptions.
- [sentry-issue-resolver](skills/sentry-issue-resolver/SKILL.md) — Diagnose from event evidence and source; implement fixes when requested.
- [signoff](skills/signoff/SKILL.md) — Commit task-owned changes, push, create/update the PR, and open it in the default browser.
- [verify](skills/verify/SKILL.md) — Prove a change works by driving the affected ArcSite surface end to end, from backend and browser pages to Knowledge Studio, the Apps, email and post-release checks, and report the evidence.

## Authoring

See [AGENTS.md](AGENTS.md) for layout conventions. Keep instructions focused on project defaults, non-obvious constraints, and useful decision criteria; avoid generic tutorials and repeated approval gates.

## Review evaluations

[PR review development cases](evals/pr-review/README.md) provide immutable historical inputs, separate scoring expectations, and an offline packet exporter for comparing reviewer changes. They are maintainer resources and are not installed with the skills.
