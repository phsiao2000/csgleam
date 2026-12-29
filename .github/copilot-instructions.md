# Copilot instructions

## Stack

- The Gleam application is in `app/`.
- Development runs in GitHub Codespaces (`.devcontainer/`), where `entr` auto-reloads `gleam run` on port 8000 and the Docker CLI is unavailable inside the app container.
- Wisp handles HTTP requests and responses; Mist runs the HTTP server.
- Lustre's HTML element and attribute APIs build server-rendered pages. Shared page structure lives in `app/src/web/layout.gleam`.
- Pico CSS is served from `app/priv/static/pico.min.css` and linked by the shared layout.
- PostgreSQL is the persistent database. Use `pog` for connections and queries; the development database runs as the `postgres` service in `.devcontainer/docker-compose.yml`.

## Repository conventions

- Keep Gleam modules under `app/src/`, using the existing `web/` and `web/pages/` organization.
- Keep HTTP routing in `app/src/app.gleam`, page/request handling in page modules, and database operations in `app/src/web/task_store.gleam`. Pass the shared `Store` into handlers rather than opening a connection per request.
- Use the existing Wisp helpers for method checks, form parsing, redirects, and responses. Build HTML with Lustre and use the shared layout for pages.
- Keep SQL and row decoding in the store module. Bind user-provided values with `pog.parameter`; do not interpolate them into SQL strings.
- Add external dependencies with `gleam add <package>` from `app/` so `gleam.toml` and `manifest.toml` stay updated; never import transitive dependencies directly.
- Preserve explicit database error handling and clear error messages. If changing PostgreSQL connection settings, keep them consistent with the Compose service; do not introduce production credentials into source.
- Format Gleam code with `gleam format`. Run checks from `app/`: `gleam test` and `gleam format --check src test`, matching the CI workflow.
