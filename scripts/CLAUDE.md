# CLAUDE.md

This file configures Claude's behavior for `scripts/`. It is not loaded at session start: Claude Code loads it once a
file under this folder is read or edited, on top of the root `CLAUDE.md`.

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
│   │   │       │   │                          opcache, permissions, server helpers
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
│   │   ├── prod/                            ← Production image: Dockerfile, deploy.sh, app/php, server/ (entrypoint.sh,
│   │   │                                      nginx, supervisor; apache is unused)
│   │   └── test/                            ← Copy of prod/ that runs with ENVIRONMENT_NAME=test (see its CLAUDE.md)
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
│   │       ├── hostinger/vps/               ← Hostinger VPS (bare metal) — not yet run on a real host (see its ABSTRACT.md)
│   │       ├── ncloud/                      ← NAVER Cloud: compute/ + base/app.sh (a standalone prod entry point,
│   │       │                              not a sourced helper — see below)
│   │       └── office/server/               ← On-premise office server deployment
│   ├── utility/
│   │   ├── docker/                          ← Docker installation + dev compose driver (_deploy.sh)
│   │   └── git/                             ← Git config (_config.sh) and the Git-flow branch scripts (_branch.sh, _flow.sh and
│   │                                          branch/develop/{start,stop,reset}.sh, branch/main/{clear,merge,rebase}.sh,
│   │                                          branch/{feature,release,hotfix}/{start,stop,finish,reset}.sh)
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
> compute, office and Hostinger prod deploys still source it from `setPlatform` (a no-op there) and then run
> `config/_messenger.sh` (`supervisorctl reread/update/start messenger-consume:*`) from `setBuild` — on those hosts
> Supervisor and `messenger-consume.conf` must be installed by hand first. The container image (`containers/prod/`)
> ships its own Supervisor config.
>
> `_project.sh` is **destructive by design**. `setProject` sources it in `console/cache.sh`,
> `containers/{prod,test}/deploy.sh`, the three platform `deploy/dev/**/deploy.sh`, every prod `deploy.sh`,
> `deploy/prod/ncloud/base/app.sh`, `utility/git/branch/develop/reset.sh`,
> `utility/git/branch/main/clear.sh` (both git scripts only after the confirmation menu) and `tools/ide/tutorial.sh`; elsewhere
> `setProject` only prints a header or runs checks.
> It stops with `setExit` when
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
| `utility/` | Cross-cutting helpers — Docker install + dev compose driver (sourced by the `deploy/dev/{linux/ubuntu,mac/os,windows/wsl}/deploy.sh` entry points — not by the router `deploy/dev/deploy.sh`), Git config (`git/_config.sh`, also sourced by those entry points and `tools/ide/tutorial.sh`) and branch workflow scripts (`git/branch/**`, which source `git/_branch.sh` and, except `develop/{stop,reset}.sh`, `git/_flow.sh`) |
| `_*.sh` (root) | Shared bootstrap sourced by every entry point — `_abstract.sh` first, then `_platform.sh` / `_project.sh` / `_environment.sh` from inside phase functions. These source `_abstract.sh` only: the `deploy/dev/{deploy,status}.sh` routers, the dev `status.sh` files, `console/{assets,message}.sh`, every git `branch/**` script except `develop/reset.sh` and `main/clear.sh`, and `tools/ai/anthropic/claude/install.sh` |
| `containers/dev/` | Local development Docker environment. Profiles come from `COMPOSE_PROFILES` in `docker-compose.env` (`core,utility`): Redis, PostgreSQL, RabbitMQ (`core`) and pgAdmin (`utility`) start by default; MySQL and MongoDB are opt-in (`database-alt`) |
| `containers/prod/` | Production container image build and local end-to-end deploy (`deploy.sh`) |
| `containers/test/` | Copy of `containers/prod/` for a local test run. Same container name and host port as prod, but built with the development branches of the shared helpers. Change both trees together |
| `deploy/dev/` | OS-specific development machine initial setup — packages, network, and security configuration. `deploy.sh` / `status.sh` at its root are routers that hand the run to the matching platform tree (see Shared Function Pattern) |
| `deploy/prod/` | Production server deployment scripts — executed via `deploy.sh` |

## PHP Version

The project default is **PHP 8.5**. There are two owners, and they must agree:

| Runtime | Source of truth | Consumers |
|---------|-----------------|-----------|
| Host (Ubuntu / WSL / macOS) | `PHP_VERSION` in `/.env.app` (Read-denied for Claude — ask the user), sourced by `_project.sh` | `bundle/app/php/_install.sh` (packages, `/etc/php/${PHP_VERSION}`), `bundle/server/nginx/_install.sh` (FPM socket); config templates carry the `__PHP_VERSION__` placeholder |
| Container | `ARG PHP_VERSION` in `containers/{prod,test}/Dockerfile` (`php:<X.Y>-fpm-alpine`) | each tree's `deploy.sh` warns when it differs from `.env.app` |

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
`setTools` — and, when it needs them, sources `_platform.sh` / `_project.sh` from inside them. Most entry points inline
their own `select` menu in `setEnvironment`; a few (`bundle/app/symfony/console/{cache,database}.sh` and the prod `status.sh` files) source `_environment.sh`.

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
`deploy.sh` goes on with the non-`dev` steps (on Linux `_platform.sh`, `apt-get autoremove` / `autoclean`, then
`utility/git/_config.sh`, which writes global and local git config) until `_project.sh` stops it in `setProject`;
`status.sh` sources no `_project.sh` and runs its checks to the end. Keep the two routers identical except for the target file name and their per-file comments.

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

## Git Utilities (English Edition) `[MUST]`

`scripts/utility/git/` is the **English edition** of `~/.claude/scripts/utility/git/` (user decision, 2026-12-23). Several sibling
repositories use that directory as an exact copy with Korean comments and messages; this repository keeps the same behavior in English.
What each script does and what to do when one stops is in `scripts/utility/git/ABSTRACT.md`; which branches to use, and when, is in
`.claude/rules/utility-git-flow-rule.md`.

1. **Fix the canonical copy first.** A session in `~/.claude` fixes and checks it there with `utility-git-manage-skill`, then ports the change to
   this tree. When you find a defect in a session of this repository, change neither copy: tell the user what is wrong and why.
2. **Comments and messages are always English** (`CLAUDE.md` → Response Constraints). Never copy the Korean files over with `cp`.
3. **The code may differ in three places only:** the inline `if [ -f ] … source … else … exit 1` check instead of `source_file`; the
   cleanup that `develop/reset.sh` and `main/clear.sh` run **after the confirmation menu** (`_project.sh`, and on Linux the trash in
   `main/clear.sh`); and the `setPlatform` of `main/clear.sh`, which removes `.DS_Store` files on macOS, warns about a leftover sudoers
   file and stops on an unknown OS. `ABSTRACT.md` has one section of its own for the last two (Local cleanup). Write everything else that
   is particular to this repository outside this directory.
4. **Keep the parts together.** When a message changes, update the table in `ABSTRACT.md` → When a script stops. When a file is added,
   removed or renamed, update every place that names it in the same change: the tree above, `.vscode/tasks.json`,
   `.idea/runConfigurations/` and others.
5. **`scripts/_abstract.sh` belongs to this repository and is not ported.** It must keep defining what these scripts use: `setStart`,
   `setEnd`, `setExit`, `PLATFORM_TYPE` and `PLATFORM_PROCESSOR`.
6. **The rules, documents and skills follow the same order.** The `utility-git-{flow,branch,commit}` rules, documents and skills and
   `utility-git-recovery-skill` in `.claude/` are English editions of the files with the same names in `~/.claude`. A rule must mean the
   same down to "In this repository", a document down to the record at the end of the canonical one, a skill as a whole: on a machine
   with `~/.claude`, its skill of the same name is used instead of the one here. What only applies here goes into that section of a
   rule and nowhere else. A session of this repository may change that section.
7. **Commits and pushes are approved separately for this repository** (`.claude/rules/utility-git-commit-rule.md`).

```bash
# Has this edition or the canonical text changed since the two were last read side by side? Changes no file here
~/.claude/scripts/manage-git.sh check symfony-scripts

# English only - must print nothing
grep -rnP '[\x{AC00}-\x{D7A3}]' scripts --include='*.sh' --include='*.md'
```

## SoT Alignment

The SoT is shared across projects. Status in this repository (re-measured 2026-12-23):

| SoT rule | Here |
|---|---|
| Package install/purge through `apt_install_packages` / `apt_purge_packages`, status through `apt_package_status` | Ported into `_abstract.sh`. Do not reintroduce `dpkg -l \| grep`; none is left under `scripts/`. **Known deviations:** the Redis, PostgreSQL, Nginx, Supervisor and RabbitMQ `_install.sh` files check with `apt_package_status` but install with a raw `apt install` / `apt-get install`; `bundle/app/symfony/config/{_command,_components,_server}.sh` and `deploy/prod/gcp/base/_cli.sh` install raw as well; `deploy/dev/linux/ubuntu/environment/_ntpd.sh` also checks with `dpkg -s`. New code uses the helpers. Use lowercase dpkg names (`modemmanager`, not `ModemManager`). The prod `ncloud`/`office`/`hostinger` deploy scripts keep `apt remove` (not purge) on purpose and only use `apt_package_status` |
| Account removal through `userdel_accounts` only; never list `redis` / `postgres` / `rabbitmq` / `epmd` | Ported; `security/_users.sh` and `packages/_remote_desktop.sh` use it. The WSL service-account block was removed |
| `source_file` helper | **Intentionally not adopted** — inline `if [ -f ] … source … else … exit 1` (see above). Convert the calls when porting a script from products-app or products-ai: `source_file` is undefined here, so each call only prints `command not found` and the run goes on, ending normally with that step skipped |
| Symfony `var/` permissions: ACL two passes with `u:` entries, `var/` only, empty web server user → `setExit` | `bundle/app/symfony/config/_permissions.sh` is the single authority and complies. `bundle/app/symfony/config/_deployment.sh` changes no owner or mode (its `chown -R` and `chmod 775 -R ./var` were removed 2026-12-23 — do not put them back). The Lightsail, NCloud, office and Hostinger deploys run `_permissions.sh` right after it, and the container `Dockerfile`s set `var/` ownership themselves. No `chmod 777` and no group hand-over — neither `bundle/server/nginx/_install.sh` nor the dev hardening scripts `deploy/dev/{linux/ubuntu,windows/wsl}/security/_users.sh` add the deploy user to the web server group, and the prod `ABSTRACT.md` manual steps say not to. Accounts joined by earlier versions keep the membership until removed by hand (`gpasswd -d "$USER" www-data`) |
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
folder-path rule has known exceptions (2026-12-23) — fix them when the file is next touched:

- `deploy/dev/{linux/ubuntu,windows/wsl}/environment/_*.sh` omit the `Environment` segment (`… - Ubuntu - Cron`,
  `… - NTP`, `… - Power`, `… - Booting - systemd - service`).
- `deploy/dev/{linux/ubuntu,windows/wsl}/packages/_*.sh` all share the bare `… - Packages` banner (no role).
- `deploy/dev/{linux/ubuntu,windows/wsl}/environment/usr/local/bin/sw-symfony-var-logs.sh` use `… - Process - App`.
- The macOS tree writes `Mac - MacOS` although the folder is `mac/os`.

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
| `bundle/app/symfony/console/cache.sh` | Sources the destructive `_project.sh` (`setProject`). Dev only: on Linux stops `messenger-consume:*` (with `sudo`) when the `supervisor` unit is active, then runs `php-cs-fixer fix ./src` + `importmap:{outdated,update}`; then, in every environment, sources `config/_deployment.sh` (requirements check in prod only, vendors, env vars, `var/` purge, `cache:clear`) and `config/assets/_assetmapper.sh`. `setDocker` runs a dangling-only `docker image prune -f` (same as `utility/docker/_deploy.sh`) and `setTools` sources `config/_server.sh` |
| `bundle/app/symfony/console/database.sh` | Menu: `clear` (wipes `migrations/*`, `dump-schema`, `rollup`), `create` (`doctrine:database:create --if-not-exists` per connection), `update` (`doctrine:schema:update --force` per entity manager — dev only), `migrate` (`make:migration` + `migrate`), `validate`, `status`. Connection and entity-manager names are read from the app's DoctrineBundle container parameters (`doctrine.connections` / `doctrine.entity_managers`) by `doctrine_names()` — never hard-code them |
| `bundle/app/symfony/config/assets/_assetmapper.sh` | Default front-end build: `tailwind:build` + `asset-map:compile` |
| `bundle/app/symfony/config/assets/_webpack.sh` | Opt-in **alternative** (Webpack Encore): `npm ci` / `npm install`, then `npm run build` (prod) or `npm run dev`. Requires `symfony/webpack-encore-bundle`; source it **instead of** `_assetmapper.sh`, never both |
| `bundle/app/symfony/config/_opcache.sh` | Prod on Linux only: restarts `php${PHP_VERSION}-fpm` after the code swap, because prod FPM runs with `opcache.validate_timestamps=0`. Source it after `_permissions.sh`. Only `deploy/prod/hostinger/vps/deploy.sh` does so; the Lightsail, NCloud compute and office deploys also restart FPM before `setBuild` and can keep serving old bytecode |
| `bundle/app/symfony/console/message.sh` | Messenger and Scheduler console commands — debug, consume, stats, failed-queue inspection, stop-workers. Option 6 runs `messenger:failed:remove --all` — **destructive**, it empties the failure transport (Messenger worker helpers live in `bundle/app/symfony/config/_messenger.sh`) |
| `utility/docker/_deploy.sh` | Compose driver — `docker network prune`, `config`, `build` (`--no-cache` in prod), `up`, then a dangling-only `docker image prune` |
| `containers/prod/deploy.sh` | Production container build and local end-to-end run |
| `containers/test/deploy.sh` | The same run with `ENVIRONMENT_NAME=test`; replaces a running prod container (VSCode task "Docker - Containers - Test - Deploy") |
| `deploy/prod/aws/ecs/deploy.sh` | AWS ECS production deploy (alternative — `setProvider` only sources the AWS CLI/S3 helpers; no ECS deploy yet) |
| `deploy/prod/aws/elasticbeanstalk/deploy.sh` | AWS Elastic Beanstalk production deploy (`setProvider` is empty) |

## Quality Gates

Baseline (re-checked 2026-12-24, ShellCheck 0.11.0): **0 findings** and **0 syntax errors** across every `*.sh` under
`scripts/`. A change that adds a finding does not merge.

```bash
# From the repository root — scripts/.shellcheckrc is picked up automatically
find scripts -name "*.sh" -exec shellcheck {} +
find scripts -name "*.sh" -exec bash -n {} \;
```

ShellCheck does not catch calls to undefined functions. After adding or renaming a helper call, confirm the
definition exists: `git grep -nE '^\s*(function\s+)?<name>\s*\(\)' scripts`.
