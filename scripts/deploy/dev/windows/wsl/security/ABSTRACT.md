# Dev Environment

## Platform

* Windows 11 - WSL2 (Ubuntu)

### Scripts in this folder

All three are **active** in `../deploy.sh` `setPlatform`.

| Script | What it does |
| --- | --- |
| `_directories.sh` | Same owner/mode changes as the ubuntu tree (`/etc/sysctl.conf`, `/etc/hosts`, `/etc/rsyslog.conf`, `/etc/crontab` + `cron.*`, `/etc/services`, `/etc/group`, `/etc/gshadow`, `/etc/passwd`, `/etc/shadow`, `/etc/login.defs`); removes `/etc/hosts.equiv` and `~/.rhosts` |
| `_files.sh` | Deletes rotated logs under `/var/log` (`*.log.N`, `*.N.gz`), runs `rm -f /var/log/supervisor/messenger-consume*`, then `journalctl --rotate` + `--vacuum-time=1s` (drops **all** archived journals). Its TPM/udev masking branch only runs on non-WSL hosts, which `deploy.sh` already rejects |
| `_users.sh` | Appends `umask 022` to `/etc/profile` and `~/.bashrc`; removes `list sync games news uucp uuidd irc speech-dispatcher` and `ftp tcpdump snmp snmpd mail proxy sssd` through `userdel_accounts` |

> No group hand-over: `_users.sh` does not add the user to `www-data` — `scripts/bundle/app/symfony/config/_permissions.sh`
> grants `var/` access with ACLs.
>
> `docker` is the exception and it is **root-equivalent**: `setDocker` (`scripts/utility/docker/_install.sh`) adds the deploy
> user to `docker`, and a member can mount the host `/` into a container — passwordless root that outlives any sudoers file
> (2026-12-18 record; see Sudo below).

### Security

#### User

* User

```bash
sudo cat /etc/shadow

# Login ID : User Password : Last changed data : MIN : MAX : WARNING : INACTIVE : EXPIRE : Flag
```

```bash
sudo lastlog -b 90
```

* Group

```bash
sudo cat /etc/group

# Group Name : x : GID : Group Members
```

```bash
sudo cat /etc/gshadow

# Group Name : Group Password : Administrator : Group Members
```

* Services

```bash
/usr/bin/systemd-sysusers --cat-config
```

* Modify passwd

```bash
sudo cat /etc/passwd

# Login ID : x : UID : GID : Description : Home Directory : Login Shell

# Accounts are removed through userdel_accounts (scripts/_abstract.sh) from security/_users.sh — not by hand.
# Never list service accounts such as redis / postgres / rabbitmq / epmd.
# _users.sh list: list sync games news uucp uuidd irc speech-dispatcher ftp tcpdump snmp snmpd mail proxy sssd

# sysusers.d: copy the vendor file to /etc/sysusers.d/ and edit the copy — /usr/lib is overwritten on upgrade
sudo cp /usr/lib/sysusers.d/basic.conf /etc/sysusers.d/basic.conf
sudo vi /etc/sysusers.d/basic.conf
~

g fax   21  -
g voice 22  -
g tape  26  -
g game  38  -

u sync       4:65534 - /bin                 /bin/sync
u games      5:60    - /usr/games           /usr/sbin/nologin

u news       9       - /var/spool/news      /usr/sbin/nologin
u uucp       10      - /var/spool/uucp      /usr/sbin/nologin

u list       38      - /var/list            /usr/sbin/nologin
u irc        39      - /run/ircd            /usr/sbin/nologin
```

```bash
sudo rm -f /etc/init.d/cups

sudo rm -f /etc/init.d/speech-dispatcher

sudo rm -f /etc/init.d/uuidd
```

#### Sudo

`../deploy.sh` opens the same temporary `NOPASSWD:ALL` window as the ubuntu tree, in the same form (2026-12-18) — the step table,
the history and the risks are in `scripts/deploy/dev/linux/ubuntu/security/ABSTRACT.md` (Sudo). This tree already validated
with `visudo -cf` before that date, but wrote the live file first and then `chmod 0440`, set no trap and removed the file
unconditionally in `setTools`.

> ⚠️ **The window is wide and covers the whole user.** It spans `setProject` → `setPhp` → `setBuild` → `setDocker`, so
> composer and npm scripts and Docker image builds run while `sudo` needs no password. sudoers rules apply to **every
> process of `${USER}`** — a Claude Code session running at the same time, including one driven through Remote Control
> from claude.ai or the mobile app, also gets passwordless root. Rules: close other Claude Code sessions before deploying,
> and Claude Code never runs `deploy.sh`. Narrowing the window to `setPlatform` (the form `~/.claude` uses) is a user
> decision — the current extent is kept (2026-12-18). The dev `deploy.sh` in `~/.claude` opens a window of its own.

```bash
ls -l /etc/sudoers.d/
sudo cat "/etc/sudoers.d/${USER:?}"    # a single NOPASSWD:ALL line means a deploy leftover
sudo rm -f "/etc/sudoers.d/${USER:?}"  # only then — never remove a file an administrator placed
```

`../status.sh` `>>>> Accounts` reports a leftover (read-only, 2026-12-18).

#### WSL boundary

Linux accounts do not bound the Windows side (2026-12-18; criteria in `~/.claude`'s
`scripts/deploy/dev/windows/wsl/security/ABSTRACT.md`):

- A Windows user becomes root without the Linux password through `wsl -u root` (Microsoft's password-reset procedure).
- The official managed-settings docs say "On WSL, `/etc/claude-code` is user-writable as well" — the managed policy is not
  a boundary against this user.
- With interop on, a session in this distribution starts Windows executables with the Windows user's rights; a session
  driven through Remote Control can do the same (inferred).
- These points were not measured on a WSL host (unverified) — `../status.sh` `>>>> Accounts` shows the local state.

#### Claude account

> Host-wide criteria (credential file `0600`, home `o-x`, session retention, account controls — Require trusted devices,
> Log out of all devices) belong to `~/.claude` (`scripts/deploy/dev/linux/ubuntu/security/ABSTRACT.md`, Claude account
> section) and are not repeated here. This section covers **sessions started in this checkout** (2026-12-18).

| Item | Now | Meaning |
| --- | --- | --- |
| Remote Control | `~/.claude` installs the managed policy `remoteControlAtStartup: true`; this repository deploys no Claude policy | Sessions started here connect to claude.ai and the mobile app automatically, and their permission prompts are forwarded to the connected device. Execution stays on this host with this user's rights |
| Permission rules | `.claude/settings.json` — deny `Bash(sudo:*)`, allow `Bash(php:*)`, `Bash(python3:*)`, `Bash(composer:*)`, `Bash(npm:*)`, `Edit(scripts/**/*)` | The official docs say a deny or ask rule "isn't a security boundary around the program" and does not stop forms such as `bash -c '…'` (<https://code.claude.com/docs/en/permissions>). An allowed interpreter can start `sudo` or `docker` without a prompt (inferred) |
| Passwordless root | the `NOPASSWD:ALL` window above (during a deploy) · `docker` membership (always) | Combined with the rows above, a Claude session can reach root without a prompt |
| Deploy script edits | `Edit(scripts/**/*)` is allowed without a prompt | The next deploy runs these scripts with `sudo` — read `git diff scripts/` before deploying |

On WSL the WSL boundary above also applies: the managed policy and the Linux accounts do not bound the Windows user.

- Rules: (1) close Claude Code sessions in this checkout before any deploy (this repository's or `~/.claude`'s); (2) Claude
  Code never runs `deploy.sh`; (3) tightening the permission rules (fewer interpreter allows, `sandbox`) and dropping
  `docker` membership are user decisions — kept as they are (2026-12-18).
- Check: `../status.sh` `>>>> Accounts` — temporary sudoers leftover, root-equivalent groups, Claude data and credential
  file modes, Remote Control policy keys (read-only).

#### Directories

* Update permission

```bash
sudo chown root:root /etc/sysctl.conf
sudo chmod 600 /etc/sysctl.conf
sudo ls -l /etc/sysctl.conf

sudo chown root:root /etc/hosts
sudo chmod 644 /etc/hosts
sudo ls -l /etc/hosts

sudo chown root:root /etc/passwd
sudo chmod 644 /etc/passwd
sudo ls -l /etc/passwd

sudo chown root:root /etc/shadow
sudo chmod 400 /etc/shadow
sudo ls -l /etc/shadow

sudo chown root:root /etc/rsyslog.conf
sudo chmod 640 /etc/rsyslog.conf
sudo ls -l /etc/rsyslog.conf

sudo chown root:root /etc/services
sudo chmod 644 /etc/services
sudo ls -l /etc/services

sudo chown root:root /etc/group
sudo chmod 644 /etc/group

sudo chown root:shadow /etc/gshadow
sudo chmod 640 /etc/gshadow

sudo chown root:root /etc/login.defs
sudo chmod 400 /etc/login.defs

sudo rm -f /etc/hosts.equiv
rm -f ~/.rhosts

sudo chown root:root /etc/crontab
sudo chmod 600 /etc/crontab

sudo chown root:root /etc/cron.d/
sudo chmod 700 /etc/cron.d/

sudo chown root:root /etc/cron.daily/
sudo chmod 700 /etc/cron.daily/

sudo chown root:root /etc/cron.hourly/
sudo chmod 700 /etc/cron.hourly/

sudo chown root:root /etc/cron.monthly/
sudo chmod 700 /etc/cron.monthly/

sudo chown root:root /etc/cron.weekly/
sudo chmod 700 /etc/cron.weekly/

sudo chown root:root /etc/cron.yearly/
sudo chmod 700 /etc/cron.yearly/
```

* umask (what `_users.sh` applies, dev)

```bash
# _users.sh appends this to /etc/profile and ~/.bashrc when absent
umask 022
```

> An idle-session timeout (`TMOUT=600` in `/etc/profile`) is a production hardening step — no script in this tree
> sets it.
