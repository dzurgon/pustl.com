# pustl.com

Landing page for **People's University STL**, a small shelf of course projects.

- `site/`: the landing page, served at `https://pustl.com/`
- `deploy/landing.sh`: copies `site/` to `~/docker/caddy/sites/pustl/home/`
- `deploy/redistricting-mo.sh`: pulls [dzurgon/redistricting-mo](https://github.com/dzurgon/redistricting-mo), builds it, and copies the output to `~/docker/caddy/sites/pustl/redistricting-mo/` (served at `/redistricting-mo/`). Until that repo has commits, it publishes `deploy/redistricting-placeholder/`.

Routing lives in the `pustl.com` block of `~/docker/caddy/Caddyfile`. `/stltornado`, `/images` and `/data` belong to the tornado project (`sites/pustl/stl-tornado/site`), so other projects must not use root-level `/images` or `/data` paths.

Both scripts only copy files. Caddy serves them directly, so no reload is needed.
