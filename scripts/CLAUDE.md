# CLAUDE.md

This file configures Claude's behavior and expertise context for this project; Claude reads it automatically when
working in this repository.

## Directory Structure & Path Context

The project infrastructure acts as a wrapper, and the related shell-script files live in the `./scripts` directory.

```text
symfony-scripts/                             ← Repository root
├── scripts/                                 ← shell-script
│   ├── bundle/                              ← Environment-independent install and configuration scripts
│   │   ├── app/                             ← PHP config files + Symfony app CLI scripts
│   │   │   ├── php/                         ← PHP install script + dev/prod FPM·CLI config (php.ini, pool.d)
│   │   │   └── symfony/                     ← Symfony operation scripts
│   │   │       ├── config/                  ← command, components, cron, database, deployment, messenger,
│   │   │       │   │                          permissions, server helpers
│   │   │       │   └── assets/              ← AssetMapper, Webpack
│   │   │       └── console/                 ← Entry points: assets, cache, database, message
│   │   ├── cache/redis/                     ← Redis install and dev/prod configuration (redis_{dev,prod}.conf;
│   │                                          the third file redis.conf is referenced by no script)
│   │   ├── database/postgresql/             ← PostgreSQL installation
│   │   ├── message/rabbitmq/                ← RabbitMQ installation
│   │   └── server/
│   │       ├── nginx/                       ← Nginx installation and configuration (conf.d/symfony.conf)
│   │       └── supervisor/                  ← Supervisor installation + Messenger worker configuration — dev only
│   ├── containers/                          ← Docker container configuration
│   │   ├── dev/                             ← Dev compose stack + docker-compose.env (see Category Purpose)
│   │   └── prod/                            ← Production image: Dockerfile, deploy.sh, app/php, server/, utility/
│   ├── deploy/                              ← OS-specific environment deployment scripts
│   │   ├── dev/                             ← Per target: environment/ network/ packages/ security/ tools/ (hardware docs)
│   │   │   ├── linux/ubuntu/                ← Ubuntu development server (desktop session)
│   │   │   ├── mac/os/                      ← macOS development environment (environment/ holds docs only)
│   │   │   ├── windows/wsl/                 ← Windows WSL2 development environment (terminal only)
│   │   │   ├── deploy.sh                    ← Router: picks this machine's platform tree, execs its deploy.sh
│   │   │   ├── status.sh                    ← Router: the same split, execs the tree's status.sh
│   │   │   └── .symfony.local.yaml          ← Symfony CLI local server template — copy to app/ (_server.sh expects it there)
│   │   └── prod/                            ← Production deployment targets (cloud providers + on-premise)
│   │       ├── aws/                         ← AWS: ecs/ elasticbeanstalk/ lightsail/ubuntu/ + base/ (_cli, _s3)
│   │       ├── gcp/                         ← GCP: cloud_run/ + base/ (_cli, _cloud_storage) — project default
│   │       ├── hostinger/vps/               ← Docs only (ABSTRACT.md) — no deploy.sh yet
│   │       ├── ncloud/                      ← NAVER Cloud: compute/ + base/app.sh (a standalone prod entry point,
│   │       │                              not a sourced helper — see below)
│   │       └── office/server/               ← On-premise office server deployment
│   ├── utility/
│   │   ├── docker/                          ← Docker installation + dev compose driver (_deploy.sh)
│   │   └── git/                             ← Git config (_config.sh, _branch.sh) and branch workflow scripts
│   │                                          (branch/develop/{start,stop,reset}.sh, branch/main/{clear,merge,rebase}.sh)
│   ├── _abstract.sh                         ← setStart / setEnd / setExit, PLATFORM_*, apt_* / userdel_accounts helpers
│   ├── _environment.sh                      ← dev/prod select menu (used by some entry points)
│   ├── _platform.sh                         ← OS and platform detection
│   ├── _project.sh                          ← Sources .env.app, prepares app/ dirs, DELETES stray files (see below)
│   ├── .shellcheckrc                        ← ShellCheck config (rules disabled for the source-based layout)
│   └── CLAUDE.md
└── tools/                                   ← Tooling docs (AI assistants, IDEs) — at the REPOSITORY ROOT, not under scripts/
```

> `.shellcheckrc` sits at `scripts/` on purpose: ShellCheck looks for it in the checked file's own
> directory and its ancestors, never a sibling, so from a subdirectory it would leave the other trees
> unguarded. The repository-root `tools/` tree (`tools/ide/tutorial.sh`,
> `tools/ai/anthropic/claude/install.sh`) is **not** under `scripts/` and therefore not covered by it.
>
> `deploy/prod/{aws,gcp}/base/` are provider CLI helpers — unrelated to the top-level `bundle/` tree.
> `deploy/prod/ncloud/base/app.sh` is the exception: it is a full entry point (bootstrap, `setStart` … `setEnd`,
> hard-coded `ENVIRONMENT_NAME="prod"`) that no other script sources; `diagram/deploy/prod/ncloud/` depicts it.
>
> `bundle/server/supervisor/_install.sh` acts only when `ENVIRONMENT_NAME == "dev"`. The Lightsail, NCloud
> compute and office prod deploys still source it from `setPlatform` (a no-op there) and then run `config/_messenger.sh`
> (`supervisorctl reread/update/start messenger-consume:*`) from `setBuild` — on those hosts Supervisor and
> `messenger-consume.conf` must be installed by hand first. The container image (`containers/prod/`) ships
> its own Supervisor config.
>
> `_project.sh` is **destructive by design** and runs from every `setProject`. It stops with `setExit` when
> `ENVIRONMENT_NAME` or `PLATFORM_TYPE` is unset, `.env.app` is missing (it sources it), or `app/` is missing.
> When `app/bin/console` exists it deletes `app/.gitignore`, `app/src/Controller/.gitignore`,
> `app/translations/.gitignore` and `app/.*.py`, creates `app/migrations/` and `app/node_modules/` when absent,
> and strips the first three lines of `app/assets/stimulus_bootstrap.js` when they are exactly the generated
> `startStimulusApp()` preamble. It always removes, relative to the repository root: `node_modules/`, `vendor/`,
> `var/`, `composer.{json,lock,phar}`, `package{,-lock}.json`, `npm-debug.log`, `yarn-error.log`,
> `phing-latest.phar`, `.php-cs-fixer.cache`, `.phpunit.result.cache`, `tests/.phpunit.result.cache`,
> **`app/Dockerfile` and `app/docker-compose.yml`**, every file named `sudo` and every `.DS_Store` under the
> working directory, and on Linux `~/java_error_in_phpstorm.hprof`. Read it before adding a new `setProject` caller.

## Category Purpose

| Category | Purpose |
|---------|---------|
| `bundle/` | Environment-independent component install and config scripts — referenced by `containers/`, `deploy/`, and `tools/ide/tutorial.sh` |
| `utility/` | Cross-cutting helpers — Docker install + dev compose driver (sourced by the `deploy/dev/{linux/ubuntu,mac/os,windows/wsl}/deploy.sh` entry points — not by the router `deploy/dev/deploy.sh`), Git config (`git/_config.sh`, also sourced by those entry points and `tools/ide/tutorial.sh`) and branch workflow scripts (`git/branch/**`, which source `git/_branch.sh`) |
| `_*.sh` (root) | Shared bootstrap sourced by every entry point — `_abstract.sh` first, then `_platform.sh` / `_project.sh` / `_environment.sh` from inside phase functions. The `deploy/dev/{deploy,status}.sh` routers and the dev `status.sh` files source `_abstract.sh` only |
| `containers/dev/` | Local development Docker environment. Profiles come from `COMPOSE_PROFILES` in `docker-compose.env` (`core,utility`): Redis, PostgreSQL, RabbitMQ (`core`) and pgAdmin (`utility`) start by default; MySQL and MongoDB are opt-in (`database-alt`) |
| `containers/prod/` | Production container image build and local end-to-end deploy (`deploy.sh`) |
| `deploy/dev/` | OS-specific development machine initial setup — packages, network, and security configuration. `deploy.sh` / `status.sh` at its root are routers that hand the run to the matching platform tree (see Shared Function Pattern) |
| `deploy/prod/` | Production server deployment scripts — executed via `deploy.sh` |

## PHP Version

The project default is **PHP 8.5**. There are two owners, and they must agree:

| Runtime | Source of truth | Consumers |
|---------|-----------------|-----------|
| Host (Ubuntu / WSL / macOS) | `PHP_VERSION` in `/.env.app` (Read-denied for Claude — ask the user), sourced by `_project.sh` | `bundle/app/php/_install.sh` (packages, `/etc/php/${PHP_VERSION}`), `bundle/server/nginx/_install.sh` (FPM socket); config templates carry the `__PHP_VERSION__` placeholder |
| Container | `ARG PHP_VERSION` in `containers/prod/Dockerfile` (`php:<X.Y>-fpm-alpine`) | `containers/prod/deploy.sh` warns when it differs from `.env.app` |

- Ubuntu < 26 installs PHP from `packages.sury.org/php` (the former `ppa:ondrej/php` is frozen); Ubuntu 26+
  uses the distro archive. macOS installs the keg-only `php@${PHP_VERSION}` formula and links it.
- From PHP 8.5 OPcache is compiled into the core — there is no `phpX.Y-opcache` package, and no config here
  loads it with `zend_extension`. Only `opcache.*` tuning is shipped.

## Shared Function Pattern

`_abstract.sh` defines the shared `PLATFORM_TYPE` / `PLATFORM_PROCESSOR` values, the three lifecycle primitives
`setStart`, `setEnd` (unsets the globals, exits 0) and `setExit` (fatal stop), and the Linux helpers
`apt_package_status`, `apt_install_packages`, `apt_purge_packages` and `userdel_accounts`. **It sources nothing else.**
Every entry point defines its own phase functions — `setEnvironment`, `setPlatform`, `setProject`, `setPhp`,
`setRedis`, `setPostgreSQL`, `setRabbitMQ`, `setNginx`, `setBuild`, `setDocker`, `setProvider`, `setUtility`,
`setTools` — and sources `_platform.sh` / `_project.sh` from inside them. Most entry points inline their own
`select` menu in `setEnvironment`; a few (`bundle/app/symfony/console/{cache,database}.sh` and the prod `status.sh` files) source `_environment.sh`.

**Exception — flat entry points.** `bundle/app/symfony/console/{assets,message}.sh` define no phase functions and
never call `setStart` / `setEnvironment`: after the bootstrap below they source only `_abstract.sh` and run a single
`select` menu inside an `app/` subshell. Keep them flat, or convert both together — do not half-convert one.

**Exception — routers.** `deploy/dev/{deploy,status}.sh` own no lifecycle: after the bootstrap below they define a
single `setPlatform` that picks `windows/wsl` (Linux with `microsoft` in `/proc/sys/kernel/osrelease`),
`linux/ubuntu` (other Linux) or `mac/os` (Darwin), refuses a non-terminal stdin (`[ ! -t 0 ]`), and
`exec "${BASH}"`s that tree's script of the same name. They never call `setStart` / `setEnd` and never source
`_platform.sh` / `_project.sh` — the exec'd script bootstraps itself and owns `setStart`, the dev menu and `setEnd`.
Run a router; never `source` it or a platform entry point (that repeats the bootstrap and ends the caller at
`setEnd`'s `exit 0`). The terminal guard lives **only** in the routers: a platform entry point run directly with no
terminal reaches EOF at its `select`, which ends with no choice, so `setPlatform` runs with `ENVIRONMENT_NAME` empty —
`deploy.sh` goes on with the non-`dev` steps (on Linux `_platform.sh` and `apt-get autoremove` / `autoclean`) until
`_project.sh` stops it in `setProject`; `status.sh` sources no `_project.sh` and runs its checks to the end. Keep the
two routers identical except for the target file name and their per-file comments.

`_platform.sh` has a `Windows` branch, but `uname -s` never returns `Windows` — WSL2 reports `Linux` and takes the
Linux branch. WSL is told apart only by the `/proc/sys/kernel/osrelease` (`microsoft`) check — in the
`deploy/dev/windows/wsl/` entry points (and its `security/_files.sh`) and in the `deploy/dev/{deploy,status}.sh`
routers, which use it to send WSL2 to `windows/wsl/` rather than `linux/ubuntu/`. Do not rely on
`PLATFORM_TYPE == "Windows"` to detect it — the routers keep that branch only for the three-way shape; it is
unreachable.

A directly-executed entry point locates the repository root by walking up from its own location, rather than by a
relative `../..` hop, because entry points sit at varying depths (`deploy/prod/aws/lightsail/ubuntu/deploy.sh` is five
levels down). Every `source` is wrapped in an existence check — a bare `source` is prohibited:

```bash
find_project_root() {
    local PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    while [[ "${PROJECT_DIR}" != "/" ]]; do
        if [[ -d "${PROJECT_DIR}/.git" ]] || [[ -f "${PROJECT_DIR}/.env.app" ]]; then
            echo "${PROJECT_DIR}"
            return 0
        fi
        PROJECT_DIR="$(dirname "${PROJECT_DIR}")"
    done
    return 1
}

PROJECT_PATH=$(find_project_root)
cd "${PROJECT_PATH}" || exit

if [ -f "${PROJECT_PATH}/scripts/_abstract.sh" ]; then
  source "${PROJECT_PATH}/scripts/_abstract.sh"
else
  echo "Please check a file : ./scripts/_abstract.sh"; exit 1
fi
```

Sourced helpers (`_*.sh`) do **not** repeat this bootstrap — they inherit `PROJECT_PATH` and `PLATFORM_TYPE` from the
calling entry point. There is **no shared `source_file` helper** — write the `if [ -f ] … source … else … exit 1`
check inline at every call site (a commented-out, opt-in source keeps the same block, commented line by line).
Full criteria (SoT): `~/.claude/output-styles/utility-shell-script-style.md`.

## SoT Alignment

The SoT is shared across projects. Status in this repository (re-measured 2026-12-14):

| SoT rule | Here |
|---|---|
| Package install/purge through `apt_install_packages` / `apt_purge_packages`, status through `apt_package_status` | Ported into `_abstract.sh`; every former `dpkg -l \| grep` site uses them. Do not reintroduce `dpkg -l \| grep`. **Known deviation:** `deploy/dev/linux/ubuntu/environment/_ntpd.sh` still checks with `dpkg -s` and installs with a raw `apt install`. Use lowercase dpkg names (`modemmanager`, not `ModemManager`). The prod `ncloud`/`office` deploy scripts keep `apt remove` (not purge) on purpose and only use `apt_package_status` |
| Account removal through `userdel_accounts` only; never list `redis` / `postgres` / `rabbitmq` / `epmd` | Ported; `security/_users.sh` and `packages/_remote_desktop.sh` use it. The WSL service-account block was removed |
| `source_file` helper | **Intentionally not adopted** — inline `if [ -f ] … source … else … exit 1` (see above) |
| Symfony `var/` permissions: ACL two passes with `u:` entries, `var/` only, empty web server user → `setExit` | `bundle/app/symfony/config/_permissions.sh` is the single authority and complies. No `chown -R`, no `chmod 777`, no group hand-over — neither `bundle/server/nginx/_install.sh` nor the dev hardening scripts `deploy/dev/{linux/ubuntu,windows/wsl}/security/_users.sh` add the deploy user to the web server group, and the prod `ABSTRACT.md` manual steps say not to. Accounts joined by earlier versions keep the membership until removed by hand (`gpasswd -d "$USER" www-data`) |
| No timing `sleep N` | `console/database.sh` no longer sleeps between synchronous commands |
| Temporary `NOPASSWD` sudoers: keep it only after `visudo -cf`, remove only the file this run created, set an `EXIT` trap | Ported 2026-12-18 into both dev `deploy.sh` (`removeTempSudoers` + `DEPLOY_TEMP_SUDOERS`, `INT`/`TERM` traps) and `setExit` in `_abstract.sh`; `utility/git/branch/main/clear.sh` only warns about a leftover. Before that the ubuntu tree skipped `visudo`, neither tree trapped, and both trees plus `clear.sh` removed the file unconditionally. The window still spans `setPlatform` → `setTools` (user decision) — `deploy/dev/linux/ubuntu/security/ABSTRACT.md` → Sudo |

Other permission rules (host Nginx, `bundle/server/nginx/`):

- Workers run as **`www-data`** (`nginx.conf` `user`), the same account as the PHP-FPM pool and the owner of its
  socket (`www-data:www-data 0660`). Never set `user root;` — only the master starts as root.
- `/var/log/nginx` is `root:adm 0755`; its files are `www-data:adm 0640`, because workers reopen them after
  logrotate's `USR1`. Never `chmod 777` anything in `scripts/**`.
- `www-data` needs read and traverse access to `/var/www/app/public` — `_install.sh` warns when it is missing
  (typically a `0750` home directory on the path). The container image (`containers/prod/`) has its own nginx
  config and is not affected.

## Header Banners

The SoT format is `# Scripts - {Category} - {Sub-Category} - {Description}`, with the **folder path** as the category
chain and the file's role last — e.g. `bundle/app/symfony/config/_server.sh` →
`# Scripts - Bundle - App - Symfony - Config - Server`. Every `*.sh` passes the first-word check below, but the full
folder-path rule has known exceptions (2026-12-14) — fix them when the file is next touched:

- `deploy/dev/{linux/ubuntu,windows/wsl}/environment/_*.sh` omit the `Environment` segment (`… - Ubuntu - Cron`,
  `… - NTP`, `… - Power`, `… - Booting - systemd - service`).
- `deploy/dev/{linux/ubuntu,windows/wsl}/packages/_*.sh` all share the bare `… - Packages` banner (no role).
- `deploy/dev/*/usr/local/bin/sw-*.sh` use `… - Process - App` / `… - Utility - Clear Logs`.
- The macOS tree writes `Mac - MacOS` although the folder is `mac/os`.
- `utility/git/_branch.sh` carries an explanation inside the banner (`( sourced : … )`).

- An optional reference URL is right-aligned so the line ends at column 120 (at least 3 spaces before it); a URL
  too long for that may push the line past 120 (`assets/_webpack.sh`).
- A longer explanation goes on a `#` comment line **below** the closing separator, not in the banner
  (see `utility/git/branch/**`).
- The root helpers keep their short form: `# Scripts - Abstract` / `Environment` / `Platform` / `Project`.

Check: `grep -rhn -m1 '^# Scripts - ' --include='*.sh' scripts` — every line must start with `Bundle`, `Containers`,
`Deploy`, `Utility` or one of the four root names. This check only covers the first segment; it cannot catch the
exceptions above.

## Usage

```bash
# Start development infrastructure — run from the project root.
# --project-directory and both --env-file flags are mandatory: compose paths are repo-root-relative, and
# without docker-compose.env COMPOSE_PROFILES is unset and no service starts. The canonical driver that
# wraps this is scripts/utility/docker/_deploy.sh (sourced from a deploy script's setDocker()).
docker compose \
  -f scripts/containers/dev/docker-compose.yml \
  --project-directory . \
  --env-file .env.app \
  --env-file scripts/containers/dev/docker-compose.env \
  up -d

# Development machine — the router picks linux/ubuntu, windows/wsl (WSL2) or mac/os and execs that tree's script.
# Run it from a terminal: it refuses a non-terminal stdin, because the dev menu is a `select`.
bash scripts/deploy/dev/deploy.sh   # initial setup (run once on a new machine)
bash scripts/deploy/dev/status.sh   # status check

# Or call a platform tree directly, e.g. the initial Ubuntu dev server setup
bash scripts/deploy/dev/linux/ubuntu/deploy.sh

# Symfony CLI local server — copy the template first (bundle/app/symfony/config/_server.sh cds into app/).
# The template serves HTTPS on 8002 — the port _server.sh checks and the IDE profiler/debug URLs use.
cp scripts/deploy/dev/.symfony.local.yaml app/.symfony.local.yaml

# Production server deploy
bash scripts/deploy/prod/office/server/deploy.sh
```

## Key Scripts

| Script | Role |
|--------|------|
| `bundle/app/php/_install.sh` | PHP install (sury.org / distro / Homebrew) + `dev`/`prod` CLI·FPM config deployment (branches on `ENVIRONMENT_NAME`) |
| `bundle/app/symfony/console/assets.sh` | Flat menu: `debug:asset-map`, `importmap:{audit,outdated,update}`, `tailwind:build` (`--watch`). It does **not** compile — `asset-map:compile` lives in `bundle/app/symfony/config/assets/_assetmapper.sh` |
| `bundle/app/symfony/console/cache.sh` | Sources the destructive `_project.sh` (`setProject`); on Linux stops `messenger-consume:*` when `supervisord` is active. Dev only: `php-cs-fixer fix ./src` + `importmap:{outdated,update}`; then, in every environment, sources `config/_deployment.sh` (requirements check, vendors, env vars, `var/` purge, `cache:clear`) and `config/assets/_assetmapper.sh`. `setDocker` runs a dangling-only `docker image prune -f` (same as `utility/docker/_deploy.sh`) and `setTools` sources `config/_server.sh` |
| `bundle/app/symfony/console/database.sh` | Menu: `clear` (wipes `migrations/*`, `dump-schema`, `rollup`), `create` (`doctrine:database:create --if-not-exists` per connection), `update` (`doctrine:schema:update --force` per entity manager — dev only), `migrate` (`make:migration` + `migrate`), `validate`, `status`. Connection and entity-manager names are read from the app's DoctrineBundle container parameters (`doctrine.connections` / `doctrine.entity_managers`) by `doctrine_names()` — never hard-code them |
| `bundle/app/symfony/config/assets/_assetmapper.sh` | Default front-end build: `tailwind:build` + `asset-map:compile` |
| `bundle/app/symfony/config/assets/_webpack.sh` | Opt-in **alternative** (Webpack Encore): `npm ci` / `npm install`, then `npm run build` (prod) or `npm run dev`. Requires `symfony/webpack-encore-bundle`; source it **instead of** `_assetmapper.sh`, never both |
| `bundle/app/symfony/console/message.sh` | Messenger and Scheduler console commands — debug, consume, stats, failed-queue inspection, stop-workers. Option 6 runs `messenger:failed:remove --all` — **destructive**, it empties the failure transport (Messenger worker helpers live in `bundle/app/symfony/config/_messenger.sh`) |
| `utility/docker/_deploy.sh` | Compose driver — `docker network prune`, `config`, `build` (`--no-cache` in prod), `up`, then a dangling-only `docker image prune` |
| `containers/dev/docker-compose.yml` | Development environment infrastructure service definitions |
| `containers/prod/deploy.sh` | Production container build and local end-to-end run |
| `deploy/dev/deploy.sh` | Router — picks the platform tree (`windows/wsl` when `/proc/sys/kernel/osrelease` contains `microsoft`, else `linux/ubuntu`; `mac/os` on Darwin) and `exec`s its `deploy.sh`. Refuses a non-terminal stdin; no `setStart` / `setEnd` of its own |
| `deploy/dev/status.sh` | Router — the same split and terminal guard, `exec`s the tree's `status.sh` |
| `deploy/dev/linux/ubuntu/deploy.sh` | Ubuntu development server initial setup |
| `deploy/dev/mac/os/deploy.sh` | Mac development server initial setup |
| `deploy/dev/windows/wsl/deploy.sh` | Windows development server initial setup |
| `deploy/prod/gcp/cloud_run/deploy.sh` | GCP Cloud Run production deploy (project default) |
| `deploy/prod/aws/ecs/deploy.sh` | AWS ECS production deploy (alternative — `setProvider` only sources the AWS CLI/S3 helpers; no ECS deploy yet) |
| `deploy/prod/aws/elasticbeanstalk/deploy.sh` | AWS Elastic Beanstalk production deploy (`setProvider` is empty) |
| `deploy/prod/aws/lightsail/ubuntu/deploy.sh` | AWS Lightsail (Ubuntu) production deploy |
| `deploy/prod/ncloud/compute/deploy.sh` | NAVER Cloud Compute production deploy |
| `deploy/prod/office/server/deploy.sh` | On-premise office server deployment |

## Quality Gates

Baseline (re-checked 2026-12-16, ShellCheck 0.11.0): **0 findings** and **0 syntax errors** across every `*.sh` under
`scripts/`. A change that adds a finding does not merge.

```bash
# From the repository root — scripts/.shellcheckrc is picked up automatically
find scripts -name "*.sh" -exec shellcheck {} +
find scripts -name "*.sh" -exec bash -n {} \;
```

ShellCheck does not catch calls to undefined functions. After adding or renaming a helper call, confirm the
definition exists: `git grep -nE '^\s*(function\s+)?<name>\s*\(\)' scripts`.
