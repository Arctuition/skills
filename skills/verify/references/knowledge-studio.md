# Knowledge Studio

- **Tests:** follow the Knowledge Studio lines in cloudservice `AGENTS.md`. PR CI runs these tests only for some paths, so run `just tk` yourself.
- **Drive a real job.** Modules that each pass on hand-built facts can still fail to compile together or match no Product. Resolve a job against the real closure and catalog, and check the resulting lines, not only that it returned.
- **Tools:** with the `arcsite-ks-update` plugin, use its `ks-update` skill to read layers, resolve a job, and run Replay. Pick the server for the environment on purpose: `ks-test` or `ks-production`. Verification does not save drafts or publish.
- **Name the environment.** Test and production content are maintained separately and have diverged. State which one each fact came from, and do not infer one from the other.
- **Baseline first.** Someone else's unpublished draft on a shared layer changes Replay results. Run the same job without your change before explaining a difference.
- **Stored shapes:** after a test deploy that changes them, run `manage.py check_knowledge_studio` in the test container. It is read-only and exits non-zero naming what the deployed code cannot read.
- **Model-backed features:** a few dozen fixed cases are enough. Show the row-by-row differences before any percentage.
