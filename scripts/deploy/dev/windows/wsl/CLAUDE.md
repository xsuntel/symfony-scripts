# CLAUDE.md

This file configures Claude's behavior for `scripts/deploy/dev/windows/wsl/`. It is not loaded at session start:
Claude Code loads it once a file under this folder is read or edited, on top of the root `CLAUDE.md`.

## Platform Premises (Non-negotiable)

This directory covers **only the WSL2 (Ubuntu) development environment on Windows**. It is a
**terminal-only environment** with no desktop session, and the premises below apply to every file in this tree.

- **GNOME is not used.** WSL2 has no desktop session, so **do not add** GUI items such as `gnome-*`
  packages, `org.gnome.SettingsDaemon.*` units, `gsettings org.gnome.*` settings,
  `/etc/xdg/autostart/**`, or `snap-store`.
- **All work happens in the terminal.** Desktop concerns such as screen blanking, auto-lock, remote
  desktop, and input methods (ibus) are **managed by the Windows host** and are not this tree's responsibility.
- **Power management does not apply.** WSL2 has no suspend/hibernate, so
  `systemctl mask sleep.target ...` has no effect either.
- When porting a file from `linux/ubuntu/`, **strip the GNOME and desktop sections first**, then apply it —
  do not diff the two trees naively, judge the removal a "gap", and revert it.

## Directory Structure & Path Context

```text
./                                           ← repository root
└── scripts/deploy/dev/windows/wsl/          ← Windows WSL2 development environment deployment scripts
    ├── environment/                         ← cron · log cleanup
    │   ├── usr/local/bin/                   ← cron executable source, installed into /usr/local/libexec/symfony-scripts/
    │   │   └── sw-symfony-var-logs.sh       ← truncate the Symfony logs above 200 MiB (host-wide jobs belong to ~/.claude)
    │   ├── ABSTRACT.md
    │   └── _crontab.sh                      ← this project's crontab section only (ownership boundary, 2026-12-16)
    ├── network/                             ← hosts file configuration
    │   ├── ABSTRACT.md
    │   └── _base.sh
    ├── packages/                            ← package installation · removal
    │   ├── ABSTRACT.md
    │   ├── _base.sh                         ← curl·git·wget·unzip·net-tools·lsof·shfmt·shellcheck
    │   ├── _network.sh                      ← remove openssh-server·telnet and friends
    │   └── _ubuntu_pro.sh                   ← remove Ubuntu Pro·unattended-upgrades
    ├── security/                            ← permissions · files · user cleanup
    │   ├── ABSTRACT.md
    │   ├── _directories.sh
    │   ├── _files.sh
    │   └── _users.sh
    ├── tools/                               ← hardware specifications
    │   ├── DESKTOP.md                       ← desktop
    │   └── LAPTOP.md                        ← laptop
    ├── ABSTRACT.md                         ← WSL2 installation · project variables · deployment procedure
    ├── deploy.sh                            ← entry point — run the initial setup
    ├── status.sh                            ← entry point — status check
    └── CLAUDE.md
```

## Differences from the ubuntu Tree

These items exist in the `linux/ubuntu/` counterpart but are **intentionally absent** from this tree. When asked
to add one, push back on the grounds of the `Platform Premises` above.

| Item | Reason for absence |
| --- | --- |
| `packages/_remote_desktop.sh` | Exists solely to remove `gnome-remote-desktop` and mask the GNOME SettingsDaemon |
| `environment/_booting.sh`·`etc/rc.local` | Boot is managed by `[boot] systemd=true` in `/etc/wsl.conf` (`ABSTRACT.md`) |
| `environment/_ntpd.sh`·`_power.sh` | Time synchronization and power are the Windows host's concern |
| The `ibus-hangul` and GNOME removal sections of `packages/_base.sh` | There is no input method and there are no desktop apps |
| The `kdump-tools crash kexec-tools` purge in `packages/_base.sh` | Not ported (the kernel belongs to the WSL2 VM) |
| The old-kernel purge in `deploy.sh` `setPlatform` | The WSL2 kernel is managed by Windows (`wsl --update`) |
| The `icmp_echo_ignore_all` section of `network/_base.sh` | Not ported (host networking belongs to Windows) |
| `security/_apparmor.sh` | Not ported |

The divergence also runs the other way — these exist **only** in this tree:

| Item | Note |
| --- | --- |
| `deploy.sh` `setBuild` sources `config/assets/_assetmapper.sh` | Commented out in the ubuntu and mac trees |
| `packages/_base.sh` installs `lsof` | Not in the ubuntu tree's package list |
| `packages/_network.sh` purges `sssd sssd-common`; `security/_users.sh` also lists `sssd` | Not in the ubuntu tree |
| `security/_files.sh` deletes rotated logs (`*.log.N`, `*.N.gz`), runs `rm -f /var/log/supervisor/messenger-consume*` and `journalctl --vacuum-time=1s` (drops **all** archived journals) | The ubuntu `_files.sh` only echoes. The `rm` contradicts the "truncate, not delete" rule of `sw-ubuntu-var-logs.sh`, which now lives only in `~/.claude`. Its TPM/udev masking branch is unreachable here because `deploy.sh` already rejects non-WSL hosts |
| ~~`sw-ubuntu-var-logs.sh` Section 3 deletes year-named files in `/etc/ufw`~~ | Removed 2026-12-16 with the file itself — the root log job belongs to `~/.claude` (`/etc/cron.d/claude-common`) |

## Authoring Conventions

The single source of truth (SoT) for shell script criteria is `~/.claude/output-styles/utility-shell-script-style.md`;
what follows are the additional conventions that apply only to this tree.

- **The header banner follows the folder path** — `# Scripts - Deploy - Dev - Windows - WSL - {role}`.
  When copying from `linux/ubuntu/`, always fix it so no `Linux - Ubuntu` is left in the **banner**. The in-body
  `# Platform - Linux - Ubuntu` label inside an `if [ "${PLATFORM_TYPE}" == "Linux" ]` branch (`packages/*.sh`)
  is correct — WSL2 reports `Linux` — and stays.
- **The platform notation in the subdirectory documents (`*/ABSTRACT.md`) is `* Windows 11 - WSL2 (Ubuntu)`**,
  under `## Platform`. The root `ABSTRACT.md` has no such line — its `## Platform` holds the Explorer/VSCode access notes.
- **Do not use macOS-only commands** — this tree is Ubuntu, so it is `md5sum`, not `md5`, `sed -i`, not `sed -i ''`
  (these frequently slip in when porting documents from `mac/os/`). Secrets such as `APP_SECRET` are generated with
  `openssl rand -hex 32` in every tree — never a hash of `date`, which is predictable.
- On top of the `PLATFORM_TYPE != Linux` check, the entry points (`deploy.sh`·`status.sh`) verify that
  `/proc/sys/kernel/osrelease` contains `microsoft`, to **block native Ubuntu machines**. The routers
  `scripts/deploy/dev/{deploy,status}.sh` apply the same test to send WSL2 here rather than to `linux/ubuntu/`.
- The sourcing order in `deploy.sh` `setPlatform` is `environment`(`_crontab`) → `network`(`_base`) →
  `packages`(`_base` → `_network` → `_ubuntu_pro`) → `security`(`_directories` → `_files` → `_users`).
  **Unlike the ubuntu tree, every group here is active** — running `deploy.sh` writes this project's crontab
  section (no `cron.allow` since 2026-12-16 — `~/.claude` owns it), may append to `/etc/hosts`, purges `openssh-server`·`telnet`·`sssd`·Ubuntu Pro·`unattended-upgrades`,
  deletes rotated logs and archived journals (`security/_files.sh`), and
  deletes the listed system accounts through `userdel_accounts` with no confirmation prompt (sysusers.d-declared
  accounts are skipped; service accounts such as `redis`/`postgres`/`rabbitmq`/`epmd` must never be listed). The ubuntu counterpart lists the same groups
  commented out (opt-in), except `environment/_crontab.sh` and `security/_apparmor.sh`, which are enabled there; skip
  the items absent per the table above. Commenting a group out here is a deliberate
  behaviour change, not a style fix.

- **Temporary sudoers window (2026-12-18).** `deploy.sh` opens `NOPASSWD:ALL` at the head of `setPlatform` and closes it at
  the end of `setTools` in the SoT form — validated stage → `install -m 0440`, own-file flag `DEPLOY_TEMP_SUDOERS`,
  `EXIT`/`INT`/`TERM` traps, cleanup in `setExit`. Do not reintroduce `touch` + `tee`, an unconditional `rm`, or a sudoers
  edit in a git utility. The window covers every process of the user, Claude Code sessions included — close them before
  deploying; Claude Code never runs `deploy.sh` (`security/ABSTRACT.md` → Sudo · WSL boundary · Claude account).

## Usage

```bash
# WSL2 development environment initial setup (run once on a new machine)
bash scripts/deploy/dev/windows/wsl/deploy.sh

# Status check
bash scripts/deploy/dev/windows/wsl/status.sh
```

## Quality Gates

```bash
# ShellCheck (respecting the rules disabled in scripts/.shellcheckrc) — 0 findings is the baseline
find scripts/deploy/dev/windows/wsl -name "*.sh" -exec shellcheck {} +

# Syntax check
find scripts/deploy/dev/windows/wsl -name "*.sh" -exec bash -n {} \;

# Verify no GNOME item has crept back in — the output must be empty
# --include='*.sh' : checks scripts only — the documents mention GNOME in prose and tables
# grep -vE ...     : drops comment (#) lines, so only executed commands are detected
grep -rniI --include='*.sh' "gnome\|gsd-\|gsettings\|xdg/autostart\|snap-store" \
  scripts/deploy/dev/windows/wsl/ | grep -vE ':[0-9]+:[[:space:]]*#'
```

## References

- `scripts/CLAUDE.md` — the overall `scripts/**` structure · category purposes · shared function pattern
- `~/.claude/output-styles/utility-shell-script-style.md` — shell script criteria (SoT)
- `scripts/deploy/dev/windows/wsl/network/ABSTRACT.md` — why `netplan`·`NetworkManager`·`ebtables`·`udev`
  interface naming are host concerns in this tree
- `scripts/deploy/dev/linux/ubuntu/` — the counterpart tree that does have a desktop session
