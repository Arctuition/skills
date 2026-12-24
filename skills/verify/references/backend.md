# Backend: endpoints, tasks, migrations

## Run this branch locally

The main checkout's `web` container (`WEB_HOST_PORT` in `.env`, default 8000, often 9003) never runs a worktree's code. In a worktree:

```bash
just worktree-init
docker compose up -d web   # add `worker` when verifying a Celery task
grep WEB_HOST_PORT .env
```

- The first start migrates an empty database, which takes about two minutes. Watch `docker compose logs -f web`. Seed only what the check needs; the README's local setup lists the commands.
- `/ping/` answering 200 means the server is up. After a Python edit the dev server restarts for a few seconds, and a frontend proxied to it shows a blank page or a false "no access" page meanwhile.
- A one-off `docker compose run web <command>` is restarted from the beginning by autoheal when no server answers its health check. Add `--label autoheal-app=false`.
- `just t -k "a or b"` loses the quotes. Use `./scripts/test.sh -q --tb=short -k "a or b"`.

Mocked providers, an empty database and tables built from the models do not cover migrations on existing rows, provider permissions, or query cost. Name those gaps, or check them on test.

## Exercise it on test

First confirm that the running version contains the change ([environments.md](environments.md)). Prefer calling the endpoint from the page that uses it, because that also checks the payload the frontend really sends. Read ids as strings in browser code: they exceed 2^53.

For code no page reaches, such as an App-only endpoint or a task, run a script inside the test container (local machine only, needs SSH):

```bash
APP=$(ssh arc-test "docker ps --filter name=test_arc_app --format '{{.ID}}' | head -1")
ssh arc-test "docker exec -i -e MALLOC_ARENA_MAX=2 $APP sh -c 'ulimit -v 2000000; exec timeout 120 python -'" < <SCRIPT>
```

- Begin the script with `import django; django.setup()`. For a read-only check, run `SET SESSION TRANSACTION READ ONLY` on the session first.
- To call a view directly, `inspect.unwrap(view)` strips every `@wraps` decorator, including `@post` and `@get` (so it skips authentication, permission checks, `call_view_func` Pydantic parsing, and `ClientError` serialization). Pass a `SimpleNamespace` request with `user`, `user_id=user.id`, and `login_session=SimpleNamespace(id=0, deleted=False, username=user.username)` for `AppRequest` views. Pydantic views take `(request, Model(...))` with an instantiated model, while legacy `v1_views.py` handlers take `(request)` alone and read `request.body` or `request.api_data`.
- Pipe scripts to `python -`; do not leave files in the container. Errors in the script itself stay out of Sentry, but services and tasks it calls still report theirs. Try one item before a batch, and stop at the first 500.
- Large scans on the test database can run out of sort memory on tables with big JSON columns. Sort in Python instead of `ORDER BY`.
- Ending the SSH client does not end the process in the container. The `timeout` above does.

## What counts as evidence

- **Endpoint:** the response body with its `code`, plus the row or page read back afterward. For a permission change, also a user of another company who must be refused.
- **Task:** the worker's log line and the stored result. The endpoint returning success only shows that the task was queued.
- **Migration:** `alembic upgrade heads` on a database that already has rows, and the old code still working on the new schema. Test deploys run the migration before rolling, and a failure there stops the release.
- **Third-party integration:** the record read back from the provider. Test may use a different provider app than production, with different permission scopes, so say so.
