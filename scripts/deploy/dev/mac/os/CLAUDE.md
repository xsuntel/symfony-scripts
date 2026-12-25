# CLAUDE.md

This file configures Claude's behavior for `scripts/deploy/dev/mac/os/`. It is not loaded at session start:
Claude Code loads it once a file under this folder is read or edited, on top of the root `CLAUDE.md`.

## Platform Premises

This directory covers the **macOS development machine** (specs in this tree's `./tools/MAC.md` / `./tools/MACBOOK.md`, not the repository-root `tools/`). Packages come from
**Homebrew**; there is no `apt`, `systemd`, or `cron.allow` here.

## Directory Structure & Path Context

```text
./                                           ← repository root
└── scripts/deploy/dev/mac/os/               ← macOS development environment deployment scripts
    ├── environment/                         ← docs only (ABSTRACT.md) — no scripts yet
    ├── network/                             ← _base.sh
    ├── packages/                            ← _base.sh
    ├── security/                            ← _users.sh
    ├── tools/                               ← hardware specs: MAC.md · MACBOOK.md
    ├── ABSTRACT.md
    ├── deploy.sh                            ← entry point — initial setup
    ├── status.sh                            ← entry point — status check
    └── CLAUDE.md
```

## Authoring Conventions

The single source of truth (SoT) for shell script criteria is `~/.claude/output-styles/utility-shell-script-style.md`;
what follows applies only to this tree.

- The header banner follows the folder path — `# Scripts - Deploy - Dev - Mac - MacOS - {role}`.
- Entry points stop unless `PLATFORM_TYPE` is `Darwin`.
- In `deploy.sh` `setPlatform`, only `packages/_base.sh` is active; `network/_base.sh` and `security/_users.sh`
  are commented out (opt-in).
- PHP is the keg-only `php@${PHP_VERSION}` formula: install the exact versioned formula and link it — a bare
  `brew list | grep php` check is wrong (see `scripts/CLAUDE.md` `## PHP Version`).
- macOS-only commands (`md5`, BSD `sed -i ''`) belong to this tree and to `Darwin` branches elsewhere (e.g.
  `bundle/app/php/_install.sh`) — the Ubuntu and WSL trees and `Linux` branches use the GNU forms.
  Secrets such as `APP_SECRET` are generated with `openssl rand -hex 32` in every tree (dev and prod
  `ABSTRACT.md`) — never a hash of `date`, which is predictable.

## Usage

```bash
# macOS development environment initial setup (run once on a new machine)
bash scripts/deploy/dev/mac/os/deploy.sh

# Status check
bash scripts/deploy/dev/mac/os/status.sh
```

## Quality Gates

```bash
# ShellCheck (respecting scripts/.shellcheckrc) — 0 findings is the baseline
find scripts/deploy/dev/mac/os -name "*.sh" -exec shellcheck {} +

# Syntax check
find scripts/deploy/dev/mac/os -name "*.sh" -exec bash -n {} \;
```

## References

- `scripts/CLAUDE.md` — overall `scripts/**` structure · shared function pattern · PHP version owners
