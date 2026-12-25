# CLAUDE.md

A copy of the production image tree (`scripts/containers/prod/`) for a local test run: the same **PHP-FPM + Nginx +
Supervisor** container, built and run by `deploy.sh`.

Read `scripts/containers/prod/CLAUDE.md` first — the file roles, build context, process model, health check, dev-stack
dependency and gotchas described there apply here unchanged. This file lists only the differences.

## How the two trees relate

Every file here is identical to its `prod` counterpart except for the paths and the environment name (measured
2026-12-23). When you change the image, a config file or `deploy.sh`, make the same change in both trees and check:

```bash
diff -r scripts/containers/prod scripts/containers/test   # only path / environment-name lines, plus the two documents
```

## What `ENVIRONMENT_NAME=test` changes

The menu in `deploy.sh` offers only `test`. The shared helpers know `prod` and "everything else", so a test run takes the
**development** branches on the host before `docker build`:

| Step | `prod` | `test` |
| --- | --- | --- |
| `composer install` | `APP_ENV=prod`, `--no-dev --optimize-autoloader` | `APP_ENV=dev`, dev packages included, ignores missing `ext-redis` / `ext-amqp` / `ext-pdo_pgsql` on the host |
| `composer dump-env prod` | Runs → `app/.env.local.php` | **Skipped** |
| Emptying `app/var/{cache,log,sessions}` | `sudo` on Linux | Without `sudo` |
| `cache:clear` | `APP_ENV=prod`, no warm-up | `APP_ENV=dev`, with warm-up |
| `tailwind:build` | `--minify` | Not minified (`-v`); `update-browserslist-db` runs every time |

## Gotchas

- **`.env.prod.local` does not reach the container.** `deploy.sh` requires `scripts/containers/test/.env.prod.local`
  (not in Git — create it by hand) and copies it to `app/.env.prod.local`. But `/.dockerignore` excludes
  `app/.env.*.local`, and without `dump-env` nothing compiles it, so those values are missing in the container.
- **A stale `app/.env.local.php` wins.** A prod build on the same machine leaves that file behind and `/.dockerignore` lets
  it through, so the test image would then run with the **prod** settings. Delete it before a test run.
- **The test run replaces the prod container.** Both `deploy.sh` files use the container name `app-php-prod`, the same
  published port (`DOCKERFILE_LOCALHOST_PORT`) and the same image name and tag (`<date>-<commit>`). Only one of the two can
  run at a time, and the later build takes over the tag.
- **This is not a PHPUnit environment.** `/.dockerignore` also excludes `app/tests` and `app/.env.test`.
