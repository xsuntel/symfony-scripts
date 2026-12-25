# CLAUDE.md

This file configures Claude's behavior for `scripts/deploy/dev/linux/ubuntu/`. It is not loaded at session start:
Claude Code loads it once a file under this folder is read or edited, on top of the root `CLAUDE.md`.

## Platform Premises

This directory covers the **native Ubuntu development machine with a GNOME desktop session** (desktop and
laptop specs in this tree's `./tools/DESKTOP.md` / `./tools/LAPTOP.md`, not the repository-root `tools/`). Unlike the WSL2 counterpart, desktop concerns — GNOME packages
and extensions, remote desktop, power management, boot, time sync — **are** this tree's responsibility.

## Directory Structure & Path Context

```text
./                                           ← repository root
└── scripts/deploy/dev/linux/ubuntu/         ← Ubuntu development machine deployment scripts
    ├── environment/                         ← boot · cron · time sync · power · log cleanup
    │   ├── etc/rc.local                     ← installed by _booting.sh
    │   ├── etc/systemd/timesyncd.conf       ← reference copy — _ntpd.sh edits the live file with sed instead
    │   ├── usr/local/bin/                   ← cron executable sources (sw-symfony-var-logs.sh — installed to
    │   │                                      /usr/local/libexec/symfony-scripts/; host-wide jobs belong to ~/.claude)
    │   ├── ABSTRACT.md · BOOTING.md
    │   └── _booting.sh · _crontab.sh · _ntpd.sh · _power.sh
    ├── network/                             ← _base.sh
    ├── packages/                            ← _base.sh (incl. GNOME app/extension cleanup) · _network.sh ·
    │                                          _remote_desktop.sh · _ubuntu_pro.sh
    ├── security/                            ← _directories.sh · _files.sh · _apparmor.sh · _users.sh
    ├── tools/                               ← hardware specs: DESKTOP.md · LAPTOP.md
    ├── ABSTRACT.md
    ├── deploy.sh                            ← entry point — initial setup
    ├── status.sh                            ← entry point — status check
    └── CLAUDE.md
```

## Authoring Conventions

The single source of truth (SoT) for shell script criteria is `~/.claude/output-styles/utility-shell-script-style.md`;
what follows applies only to this tree.

- The header banner follows the folder path — `# Scripts - Deploy - Dev - Linux - Ubuntu - {role}`.
- Both entry points (`deploy.sh` · `status.sh`) stop unless `PLATFORM_TYPE` is `Linux`. There is **no** inverse
  WSL guard: a WSL2 shell also reports `Linux` and is not rejected here, so run `windows/wsl/` on WSL instead —
  or run the router `scripts/deploy/dev/{deploy,status}.sh`, which makes that split itself.
- In `deploy.sh` `setPlatform`, every `environment` / `network` / `packages` / `security` group is **commented out
  by default** — they are opt-in, one-time machine changes. Enable a group deliberately; do not uncomment them
  wholesale. Exception: `environment/_crontab.sh` is **enabled** (2026-12-16) — it only manages this project's own
  crontab section and is meant to be re-run (`environment/ABSTRACT.md`). So is `security/_apparmor.sh` (2026-12-16) — it
  only registers this checkout with the host AppArmor profiles that `~/.claude` owns, and does nothing while `app/` is
  empty (`security/ABSTRACT.md` → AppArmor). The listed order is `environment` (`_booting` → `_crontab` → `_ntpd` → `_power`) → `network` (`_base`)
  → `packages` (`_base` → `_network` → `_remote_desktop` → `_ubuntu_pro`) → `security`
  (`_directories` → `_files` → `_apparmor` → `_users`).
- **Temporary sudoers window (2026-12-18).** `deploy.sh` opens `NOPASSWD:ALL` at the head of `setPlatform` and closes it at
  the end of `setTools` in the SoT form — validated stage → `install -m 0440`, own-file flag `DEPLOY_TEMP_SUDOERS`,
  `EXIT`/`INT`/`TERM` traps, cleanup in `setExit`. Do not reintroduce `touch` + `tee`, an unconditional `rm`, or a sudoers
  edit in a git utility. The window covers every process of the user, Claude Code sessions included — close them before
  deploying; Claude Code never runs `deploy.sh` (`security/ABSTRACT.md` → Sudo · Claude account).
- When porting a change to `windows/wsl/`, strip the GNOME and desktop sections first — see the
  `Differences from the ubuntu Tree` table in `scripts/deploy/dev/windows/wsl/CLAUDE.md`.

## Usage

```bash
# Ubuntu development machine initial setup (run once on a new machine)
bash scripts/deploy/dev/linux/ubuntu/deploy.sh

# Status check
bash scripts/deploy/dev/linux/ubuntu/status.sh
```

## Quality Gates

```bash
# ShellCheck (respecting scripts/.shellcheckrc) — 0 findings is the baseline
find scripts/deploy/dev/linux/ubuntu -name "*.sh" -exec shellcheck {} +

# Syntax check
find scripts/deploy/dev/linux/ubuntu -name "*.sh" -exec bash -n {} \;
```

## References

- `scripts/CLAUDE.md` — overall `scripts/**` structure · shared function pattern · PHP version owners
- `scripts/deploy/dev/windows/wsl/` — the terminal-only counterpart
