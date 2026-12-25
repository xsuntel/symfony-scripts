# Dev Environment

## Platform

* Linux - Ubuntu Desktop

### Scripts in this folder

`_directories.sh`, `_files.sh` and `_users.sh` are opt-in from `../deploy.sh` `setPlatform` (commented out by default);
`_apparmor.sh` is enabled (2026-12-16) because it touches nothing while `app/` is empty.

| Script | What it does |
| --- | --- |
| `_directories.sh` | Sets owner/mode on `/etc/sysctl.conf`, `/etc/hosts`, `/etc/rsyslog.conf`, `/etc/crontab` + `cron.*`, `/etc/services`, `/etc/group`, `/etc/gshadow` (`root:shadow 640`), `/etc/passwd`, `/etc/shadow` (`400`), `/etc/login.defs` (`400`); removes `/etc/hosts.equiv` and `~/.rhosts` |
| `_files.sh` | Prints a header only — no action yet |
| `_apparmor.sh` | Registers this checkout with the host AppArmor profiles — writes `/etc/apparmor.d/tunables/products-app.d/symfony-scripts` (`@{PRODUCTS_APP_PATH}+=<checkout>`) and reloads the host php-fpm / symfony profiles when installed. Nothing while `app/bin/console` is absent |
| `_users.sh` | Appends `umask 022` to `/etc/profile` and `~/.bashrc`; passes `list sync games news uucp uuidd irc speech-dispatcher ftp tcpdump snmp snmpd mail proxy` to `userdel_accounts`, which deletes only accounts that exist **and** are not declared in `sysusers.d`. On Ubuntu 26.04 every listed account that exists is declared there, so all of them are reported as `Skip` |

> No group hand-over: `_users.sh` does not add the user to `www-data` — `scripts/bundle/app/symfony/config/_permissions.sh`
> grants `var/` access with ACLs.
>
> `docker` is the exception and it is **root-equivalent**: `setDocker` (`scripts/utility/docker/_install.sh`) adds the deploy
> user to `docker`, and a member can mount the host `/` into a container — passwordless root that outlives any sudoers file
> (2026-12-18 record; see Sudo below).

### User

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
# _users.sh list: list sync games news uucp uuidd irc speech-dispatcher ftp tcpdump snmp snmpd mail proxy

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

### Sudo

`../deploy.sh` opens a **temporary `${USER} ALL=(ALL) NOPASSWD:ALL` window** for a `dev` deploy (2026-12-18, read from the code):

| Step | Where | Behaviour |
| --- | --- | --- |
| Open | `setPlatform` head, only when `/etc/sudoers.d/${USER}` is absent | Stages the line in a `mktemp` file, checks it with `visudo -cf`, then `install -m 0440 -o root -g root`. A failed check removes the stage and stops through `setExit` |
| Close | end of `setTools` → `removeTempSudoers` | Removes the file **only when this run created it** (`DEPLOY_TEMP_SUDOERS`) — a file an administrator placed is left alone |
| Interrupt | `EXIT` / `INT` / `TERM` traps, and `setExit` (`_abstract.sh` calls `removeTempSudoers` before its `SIGKILL`) | Only an external `SIGKILL` or a power loss leaves the file behind |

> **Until 2026-12-18** this tree wrote the file with `touch` + `tee -a` and no `visudo` check, neither dev tree set a trap
> (Ctrl-C or `setExit` left permanent passwordless sudo), and both `setTools` and `scripts/utility/git/branch/main/clear.sh`
> removed `/etc/sudoers.d/${USER}` whenever it existed — an administrator's file included. The SoT
> (`~/.claude/output-styles/utility-shell-script-style.md`) requires the validated, own-file, trapped form; `clear.sh` now
> only warns.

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

### Claude account

> Host-wide criteria (credential file `0600`, home `o-x`, session retention, account controls — Require trusted devices,
> Log out of all devices) belong to `~/.claude` (`scripts/deploy/dev/linux/ubuntu/security/ABSTRACT.md`, Claude account
> section) and are not repeated here. This section covers **sessions started in this checkout** (2026-12-18).

| Item | Now | Meaning |
| --- | --- | --- |
| Remote Control | `~/.claude` installs the managed policy `remoteControlAtStartup: true`; this repository deploys no Claude policy | Sessions started here connect to claude.ai and the mobile app automatically, and their permission prompts are forwarded to the connected device. Execution stays on this host with this user's rights |
| Permission rules | `.claude/settings.json` — deny `Bash(sudo:*)`, allow `Bash(php:*)`, `Bash(python3:*)`, `Bash(composer:*)`, `Bash(npm:*)`, `Edit(scripts/**/*)` | The official docs say a deny or ask rule "isn't a security boundary around the program" and does not stop forms such as `bash -c '…'` (<https://code.claude.com/docs/en/permissions>). An allowed interpreter can start `sudo` or `docker` without a prompt (inferred) |
| Passwordless root | the `NOPASSWD:ALL` window above (during a deploy) · `docker` membership (always) | Combined with the rows above, a Claude session can reach root without a prompt |
| Deploy script edits | `Edit(scripts/**/*)` is allowed without a prompt | The next deploy runs these scripts with `sudo` — read `git diff scripts/` before deploying |

- Rules: (1) close Claude Code sessions in this checkout before any deploy (this repository's or `~/.claude`'s); (2) Claude
  Code never runs `deploy.sh`; (3) tightening the permission rules (fewer interpreter allows, `sandbox`) and dropping
  `docker` membership are user decisions — kept as they are (2026-12-18).
- Check: `../status.sh` `>>>> Accounts` — temporary sudoers leftover, root-equivalent groups, Claude data and credential
  file modes, Remote Control policy keys (read-only).

### AppArmor

`_apparmor.sh` **only registers this checkout** with the host-level profiles (2026-12-16 ownership boundary). It ships no
profile, sysctl drop-in or `local/` override — those, and the profile check / complain → enforce procedure, belong to
`~/.claude` (`scripts/deploy/dev/linux/ubuntu/security/ABSTRACT.md` → `#### AppArmor`).

| Item | Owner |
| --- | --- |
| `apparmor-utils` · `/etc/sysctl.d/99-apparmor-security.conf` · `local/{usr.bin.wsdd,ubuntu_pro_esm_cache}` | `~/.claude` |
| One profile per host executable: `products-app-cron` · `products-app-php-fpm` · `products-app-symfony` | `~/.claude` |
| Base tunable `tunables/products-app` (`=` list + `include if exists <tunables/products-app.d>`) | `~/.claude` |
| Registration `tunables/products-app.d/symfony-scripts` | **this repository** (`_apparmor.sh`) |

* Why no profile of its own — AppArmor attaches one profile per executable. `php-fpm8.5` and `/usr/bin/symfony` are host
  binaries, so a per-checkout profile is a second claimant, and with two claimants the kernel attaches **neither**
  (`info="conflicting profile attachments"`, observed 2026-12-15 on the dev host). Only the checkout path differs per
  project, so that is all a project contributes — the distribution's own `tunables/home` + `home.d/` shape.
* Order-independent — each project writes only its own registration and `~/.claude` writes only the base. Host profiles
  not installed yet: the registration waits. Installed: the module compiles them against the new registration first
  (`apparmor_parser -Q`), reloads php-fpm then symfony, and restores the previous registration if the compile fails.
* While `app/` is empty (until `tools/ide/tutorial.sh`), the module prints `nothing to register` and runs no `sudo`.

> ⚠️ Keep only `+=` lines in `tunables/products-app.d/`. A file that uses `=` there makes the whole php-fpm / symfony
> profile fail to compile (apparmor_parser 5.0.2, measured 2026-12-16).

```bash
# Check
cat /etc/apparmor.d/tunables/products-app.d/symfony-scripts
grep -n 'products-app.d' /etc/apparmor.d/tunables/products-app
sudo aa-status | grep products-app

# Unregister (checkout removed or moved)
sudo rm /etc/apparmor.d/tunables/products-app.d/symfony-scripts
for p in products-app-php-fpm products-app-symfony; do sudo apparmor_parser -r -T -W /etc/apparmor.d/$p; done
```
