# CLAUDE.md

The production application image: **PHP-FPM + Nginx + Supervisor in a single container**, serving the
Symfony app on port 8080. Built and run by `deploy.sh`.

`scripts/containers/test/` is a parallel copy of this tree that differs only in its paths and in the environment name it
sets — see `scripts/containers/test/CLAUDE.md`. Apply a change to the image or to `deploy.sh` in both trees.

## Files

| Path | Role |
| --- | --- |
| `Dockerfile` | The image. Single stage, `php:8.5-fpm-alpine` base (OPcache built in — not enabled separately) |
| `deploy.sh` | Host-side driver: free the port → build the app → build the image → run → verify |
| `.env.prod.local` | Copied to `app/.env.prod.local` by `setBuild()` before `composer dump-env prod`. **Currently git-tracked** and there is no `.dist` template — keep real credentials out of it |
| `app/php/etc/php-fpm.d/www.conf` | The FPM pool (`www-data`, `127.0.0.1:9000`) |
| `app/php/etc/conf.d/docker-php-ext-opcache.ini` | OPcache, production tuning (no `zend_extension` — built in since 8.5) |
| `app/php/etc/conf.d/docker-php-ext-opcache-preload.ini` | `opcache.preload`, kept separate so the entrypoint can drop it |
| `server/nginx/etc/nginx/nginx.conf` | Global nginx config |
| `server/nginx/etc/nginx/http.d/www.conf` | The Symfony vhost |
| `server/entrypoint.sh` | PID 1 — drops the preload ini when `config/preload.php` is absent, then `exec`s supervisord |
| `server/supervisor/etc/supervisord.conf` | Process supervision for php-fpm and nginx |
| `server/supervisor/etc/supervisor.d/messenger-consume.ini` | The two Messenger workers |
| `server/apache/` | **Unused.** Reference only — Nginx is the project standard |
| `ABSTRACT.md` | Operator walkthrough: prepare `.env.prod.local`, run `deploy.sh`, inspect the container |

## Build context

The build context is the **repository root** — `deploy.sh` passes `"${PROJECT_PATH}"` — so every
`COPY` path in the Dockerfile is repo-root-relative. What reaches the build is filtered by
`/.dockerignore`: secrets (`app/.env.*.local`), runtime artifacts (`app/var/{cache,log,sessions,tailwind}`) and dev-only sources
are excluded **there**, rather than being `rm`'d in a later layer where they would still sit in the
image history.

## The image is not hermetic, by design

`deploy.sh setBuild()` runs these **on the host, before `docker build`**, with `ENVIRONMENT_NAME=prod` (the
only environment its menu offers). After copying `.env.prod.local` into `app/`, it sources two helpers, in this order:

1. `bundle/app/symfony/config/_deployment.sh`
   1. `symfony check:requirements` when the Symfony CLI is present — informational only, and it checks the
      **host** PHP, not the image's. Nothing is added to `composer.json`
   2. `composer install --no-dev --optimize-autoloader` → `app/vendor/`
   3. `composer dump-env prod` → `app/.env.local.php` (this is why the raw dotenv files can be ignored). It runs
      after step 2 because `dump-env` is a Symfony Flex command that only exists once `vendor/` does
   4. Empty `app/var/{cache,log,sessions}` (`sudo` on Linux), then `cache:clear --no-warmup --no-optional-warmers`
2. `bundle/app/symfony/config/assets/_assetmapper.sh`
   1. `npm init -y` only when `package.json` is missing; `npm install` + `update-browserslist-db` only when
      `package-lock.json` is missing
   2. `tailwind:build --minify`
   3. `asset-map:compile` → `app/public/assets/`

The Dockerfile then copies the already-built result. Changing this to build inside the image means
adding Composer and the full build toolchain to the runtime layer.

## Process model

`entrypoint.sh` does two things: it removes `docker-php-ext-opcache-preload.ini` when the app ships no
`config/preload.php` (a missing preload script is a php-fpm startup FATAL), then
`exec /usr/bin/supervisord -n -c /etc/supervisord.conf`.

- **`exec`** so supervisord becomes PID 1 and receives `SIGTERM` from `docker stop` directly. Without
  it the shell stays PID 1, never forwards the signal, and every stop waits the full grace period for
  `SIGKILL`.
- **`-n`** so supervisord stays in the foreground; without it it daemonizes and the container exits.

Supervisor owns every process — the entrypoint must not start any of them itself.

| Program | Priority | User | Stop signal |
| --- | --- | --- | --- |
| `php-fpm` | 10 | root master → `www-data` workers | `QUIT` (graceful) |
| `nginx` | 20 | root master → `nginx` workers | `QUIT` (graceful) |
| `messenger-consume_00`, `_01` | 30 | `www-data` | `TERM` (finishes the in-flight message) |

php-fpm has the lower priority so it is accepting connections before nginx starts proxying to it.
`supervisorctl status` should show all four RUNNING; a missing worker means the `[include]` section
of `supervisord.conf` is not being read.

## Health check

`location = /healthcheck.php` in the nginx vhost is **short-circuited with `return 200;`** — it never
executes `app/public/healthcheck.php`. That is deliberate: it proves nginx is serving without
depending on PHP-FPM having a free worker, so a saturated pool does not read as a dead container. The
Dockerfile `HEALTHCHECK` and `deploy.sh`'s startup poll both target it.

## Dependency on the dev compose stack

`deploy.sh` runs the container with `--net <name>_back-end`, the network created by
`scripts/containers/dev/docker-compose.yml`; `<name>` is read from that file's top-level `name:`
(`symfony` by default, so `symfony_back-end`). **The dev stack must be up first**, and
`.env.prod.local` must name the services as Compose names them —
`symfony-redis-dev`, `symfony-postgres-dev`, `symfony-rabbitmq-dev`. See
`scripts/containers/dev/CLAUDE.md`.

This is a local end-to-end test topology. Real deployments (Cloud Run, ECS) are meant to inject those
hosts as secrets instead — note that neither `scripts/deploy/prod/gcp/cloud_run/deploy.sh` nor
`scripts/deploy/prod/aws/ecs/deploy.sh` wires that up yet (no `--set-secrets`).

## Gotchas

- **`zz-docker.conf` is removed in STEP 05.** It overrides the pool to listen on `[::]:9000`, which
  would break the `fastcgi_pass 127.0.0.1:9000` in the nginx vhost.
- **Timeout ordering is load-bearing:** nginx `fastcgi_read_timeout 180s` < php-fpm
  `request_terminate_timeout 200`. FPM must be the one to kill a runaway request, so it logs a
  backtrace instead of nginx returning a bare 504. Change one and change the other.
- **`add_header` does not merge.** Any location in the vhost that sets its own header must repeat the
  three security headers, or it loses them.
- `opcache.validate_timestamps = 0` means **the image never picks up source changes** — rebuild, do
  not exec in and edit.
