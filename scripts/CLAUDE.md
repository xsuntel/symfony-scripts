# CLAUDE.md

This file configures Claude's behavior and expertise context for this project; Claude reads it automatically when
working in this repository.

## Directory Structure & Path Context

The project infrastructure acts as a wrapper, and the related shell-script files live in the `./scripts` directory.

```text
symfony-scripts/                             ← Repository root
├── scripts/                                 ← shell-script
│   ├── base/                                ← Environment-independent install and configuration scripts
│   │   ├── app/                             ← PHP config files + Symfony app CLI scripts
│   │   │   ├── php/                         ← PHP install script + dev/prod FPM·CLI config (php.ini, pool.d)
│   │   │   └── symfony/                     ← Symfony operation scripts
│   │   │       ├── base/                    ← CLI, components, deployment, local server helpers
│   │   │       ├── config/                  ← cron, database, messenger, permissions
│   │   │       │   └── assets/              ← AssetMapper, Webpack
│   │   │       └── console/                 ← Entry points: assets, cache, database, message
│   │   ├── cache/redis/                     ← Redis install and dev/prod configuration (redis_{dev,prod}.conf)
│   │   ├── database/postgresql/             ← PostgreSQL installation
│   │   ├── message/rabbitmq/                ← RabbitMQ installation
│   │   ├── server/
│   │   │   ├── nginx/                       ← Nginx installation and configuration (symfony.conf)
│   │   │   └── supervisor/                  ← Supervisor installation + Messenger worker configuration
│   │   ├── utility/
│   │   │   ├── docker/                      ← Docker installation + dev compose driver (_deploy.sh)
│   │   │   └── git/                         ← Git config (base/) and branch workflow scripts (branch/)
│   │   ├── _abstract.sh                     ← setStart / setEnd / setExit + PLATFORM_TYPE, PLATFORM_PROCESSOR
│   │   ├── _environment.sh                  ← dev/prod select menu (used by some entry points)
│   │   ├── _platform.sh                     ← OS and platform detection
│   │   └── _project.sh                      ← Sources .env.app, prepares project directories
│   ├── containers/                          ← Docker container configuration
│   │   ├── dev/                             ← Dev compose stack + docker-compose.env (see Category Purpose)
│   │   └── prod/                            ← Production image: Dockerfile, deploy.sh, app/php, server/, utility/
│   ├── deploy/                              ← OS-specific environment deployment scripts
│   │   ├── dev/                             ← Per target: environment/ network/ packages/ security/
│   │   │   ├── linux/ubuntu/                ← Ubuntu development server
│   │   │   ├── mac/os/                      ← macOS development environment (environment/ holds docs only)
│   │   │   └── windows/wsl/                 ← Windows development environment
│   │   └── prod/                            ← Production deployment targets (cloud providers + on-premise)
│   │       ├── aws/                         ← AWS: ecs/ elasticbeanstalk/ lightsail/ubuntu/ + base/ (_cli, _s3)
│   │       ├── gcp/                         ← GCP: cloud_run/ + base/ (_cli, _cloud_storage) — project default
│   │       ├── hostinger/vps/               ← Docs only (_ABSTRACT.md) — no deploy.sh yet
│   │       ├── ncloud/                      ← NAVER Cloud: compute/ + base/app.sh
│   │       └── office/server/               ← On-premise office server deployment
│   ├── .shellcheckrc                        ← ShellCheck config (rules disabled for the source-based layout)
│   └── CLAUDE.md
└── tools/                                   ← Tooling docs (AI assistants, IDEs) — at the REPOSITORY ROOT, not under scripts/
```

> `.shellcheckrc` sits at `scripts/` rather than inside `base/` on purpose: ShellCheck looks for it in
> the checked file's own directory and its ancestors, never a sibling, so from `base/` it would leave
> `containers/` and `deploy/` unguarded. The repository-root `tools/` tree (`tools/ide/tutorial.sh`,
> `tools/ai/anthropic/claude/install.sh`) is **not** under `scripts/` and therefore not covered by it.

## Category Purpose

| Category | Purpose |
|---------|---------|
| `base/` | Environment-independent component install and config scripts — referenced by both `containers/` and `deploy/` |
| `containers/dev/` | Local development Docker environment. Profiles come from `COMPOSE_PROFILES` in `docker-compose.env` (`core,utility`): Redis, PostgreSQL, RabbitMQ (`core`) and pgAdmin (`utility`) start by default; MySQL and MongoDB are opt-in (`database-alt`) |
| `containers/prod/` | Production container image build and local end-to-end deploy (`deploy.sh`) |
| `deploy/dev/` | OS-specific development machine initial setup — packages, network, and security configuration |
| `deploy/prod/` | Production server deployment scripts — executed via `deploy.sh` |

## PHP Version

The project default is **PHP 8.5**. There are two owners, and they must agree:

| Runtime | Source of truth | Consumers |
|---------|-----------------|-----------|
| Host (Ubuntu / WSL / macOS) | `PHP_VERSION` in `/.env.app`, sourced by `base/_project.sh` | `base/app/php/_install.sh` (packages, `/etc/php/${PHP_VERSION}`), `base/server/nginx/_install.sh` (FPM socket); config templates carry the `__PHP_VERSION__` placeholder |
| Container | `ARG PHP_VERSION` in `containers/prod/Dockerfile` (`php:<X.Y>-fpm-alpine`) | `containers/prod/deploy.sh` warns when it differs from `.env.app` |

- Ubuntu < 26 installs PHP from `packages.sury.org/php` (the former `ppa:ondrej/php` is frozen); Ubuntu 26+
  uses the distro archive. macOS installs the keg-only `php@${PHP_VERSION}` formula and links it.
- From PHP 8.5 OPcache is compiled into the core — there is no `phpX.Y-opcache` package, and no config here
  loads it with `zend_extension`. Only `opcache.*` tuning is shipped.

## Shared Function Pattern

`base/_abstract.sh` defines only the shared `PLATFORM_TYPE` / `PLATFORM_PROCESSOR` values and the three lifecycle
primitives `setStart`, `setEnd` (unsets the globals, exits 0) and `setExit` (fatal stop). **It sources nothing else.**
Every entry point defines its own phase functions — `setEnvironment`, `setPlatform`, `setProject`, `setPhp`,
`setRedis`, `setPostgreSQL`, `setRabbitMQ`, `setNginx`, `setBuild`, `setDocker`, `setProvider`, `setUtility`,
`setTools` — and sources `_platform.sh` / `_project.sh` from inside them. Most entry points inline their own
`select` menu in `setEnvironment`; a few (`console/database.sh`, the prod `status.sh` files) source `_environment.sh`.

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
  echo "Please check a file : ./scripts/_abstract.sh" && exit
fi
```

Sourced helpers (`_*.sh`) do **not** repeat this bootstrap — they inherit `PROJECT_PATH` and `PLATFORM_TYPE` from the
calling entry point. Full criteria (SoT): `~/.claude/output-styles/utility-shell-script-style.md` — the project
`.claude/rules/` tree no longer exists.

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

# Initial Ubuntu dev server setup (run once on a new machine)
bash scripts/deploy/dev/linux/ubuntu/deploy.sh

# Production server deploy
bash scripts/deploy/prod/office/server/deploy.sh
```

## Key Scripts

| Script | Role |
|--------|------|
| `base/app/php/_install.sh` | PHP install (sury.org / distro / Homebrew) + `dev`/`prod` CLI·FPM config deployment (branches on `ENVIRONMENT_NAME`) |
| `base/app/symfony/console/assets.sh` | AssetMapper asset compilation |
| `base/app/symfony/console/cache.sh` | Symfony cache clear and warm-up |
| `base/app/symfony/console/database.sh` | Doctrine migration execution |
| `base/app/symfony/console/message.sh` | Messenger and Scheduler console commands — debug, consume, stats, failed-queue inspection, stop-workers (Messenger worker helpers live in `base/app/symfony/config/_messenger.sh`) |
| `base/utility/docker/_deploy.sh` | Dev compose driver — `config`, `up`, network cleanup |
| `containers/dev/docker-compose.yml` | Development environment infrastructure service definitions |
| `containers/prod/deploy.sh` | Production container build and local end-to-end run |
| `deploy/dev/linux/ubuntu/deploy.sh` | Ubuntu development server initial setup |
| `deploy/dev/mac/os/deploy.sh` | Mac development server initial setup |
| `deploy/dev/windows/wsl/deploy.sh` | Windows development server initial setup |
| `deploy/prod/gcp/cloud_run/deploy.sh` | GCP Cloud Run production deploy (project default) |
| `deploy/prod/aws/ecs/deploy.sh` | AWS ECS production deploy (alternative — provider step not implemented yet) |
| `deploy/prod/aws/elasticbeanstalk/deploy.sh` | AWS Elastic Beanstalk production deploy (provider step not implemented yet) |
| `deploy/prod/aws/lightsail/ubuntu/deploy.sh` | AWS Lightsail (Ubuntu) production deploy |
| `deploy/prod/ncloud/compute/deploy.sh` | NAVER Cloud Compute production deploy |
| `deploy/prod/office/server/deploy.sh` | On-premise office server deployment |
