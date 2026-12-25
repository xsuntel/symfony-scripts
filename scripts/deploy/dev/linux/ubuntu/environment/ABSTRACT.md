# Scripts - Linux

## Dev Environment

## Platform

* Linux - Ubuntu Desktop

### System

### Scripts in this folder

All four are wired into `../deploy.sh` `setPlatform`. `_crontab.sh` is **enabled** (since 2026-12-16; it manages only this
project's own crontab section); `_booting.sh`, `_ntpd.sh` and `_power.sh` are commented out by default (opt-in).

| Script | What it does |
| --- | --- |
| `_booting.sh` | Installs `etc/rc.local` as `/etc/rc.local` (mode `755`), runs `systemctl daemon-reload` and starts `rc-local.service` when it is not active — there is no enable step, because `systemd-rc-local-generator` wires the unit (see `BOOTING.md`); masks the GNOME `SettingsDaemon.Smartcard` / `.Wacom` user units |
| `_crontab.sh` | **This project's own cron only** (ownership boundary, 2026-12-16): installs `usr/local/bin/sw-symfony-var-logs.sh` into `/usr/local/libexec/symfony-scripts/` and writes the `# >>>> BEGIN/END symfony-scripts cron` section of the user's crontab — every 15 minutes, truncating Symfony logs only above 200 MiB, with a project-named `flock` lock. It removes the legacy `/etc/cron.d/symfony-scripts` only once `/etc/cron.d/claude-common` exists, and cleans legacy crontab lines only outside every managed section |
| `_ntpd.sh` | Installs `systemd-timesyncd` when missing and sets `NTP=0.kr.pool.ntp.org 1.kr.pool.ntp.org` and `FallbackNTP=ntp.ubuntu.com` in the live `/etc/systemd/timesyncd.conf`. Each line is replaced whole, commented or not, so your own values there are overwritten and a value doubled by the earlier version is repaired (`etc/systemd/timesyncd.conf` here is a reference copy only) |
| `_power.sh` | The GNOME `gsettings` and `systemctl mask` commands under "Power" below |

> **Ownership boundary (2026-12-16).** Host-wide cron — `/etc/cron.allow` · `/etc/cron.deny`, the root jobs
> (`sw-ubuntu-var-logs` · `hw-memory-usage` in `/etc/cron.d/claude-common`), Claude transcript cleanup and the Docker
> disk report — belongs to `~/.claude`'s same-path `_crontab.sh`. This tree's copy of `sw-ubuntu-var-logs.sh` was removed
> as a duplicate. Before that, this module wrote `/etc/cron.allow` (mode 644) and its own `/etc/cron.d/symfony-scripts`,
> ran the Symfony log job **as root** with `sudo tee` and an unconditional hourly truncate, and deleted every crontab
> line naming `sw-symfony-var-logs.sh` or `ubuntu-var-logs.sh` — including other repositories' sections.
> The Symfony log job now runs from the user's crontab: `app/var/log/*` belongs to the deploying user, so no root is needed.
> Independence rules shared with `~/.claude`, products-ai and products-app: each repository touches only its own crontab
> section (legacy cleanup outside every managed section), installs into `/usr/local/libexec/<project>/` instead of shared
> `/usr/local/bin` names, and uses project-named lock files.
> `../security/_directories.sh` sets `/etc/crontab` to `600` and the `cron.*` directories to `700` — the same modes
> as the commands below.

### Crontab

* Update cron

```bash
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

sudo ls -l /etc/crontab

sudo vi /etc/crontab
~
#17 * * * * root cd / && run-parts --report /etc/cron.hourly
#25 6 * * * root test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.daily; }
#47 6 * * 7 root test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.weekly; }
#52 6 1 * * root test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.monthly; }
```

* Check status

```bash
sudo systemctl status cron
```

* Modify crontab

```bash
sudo vi /etc/crontab
~
01 02 15 * * root /root/backup.sh
```

### Test a cron job

Test a schedule without changing the system clock: add a temporary every-minute entry, watch the cron journal,
then remove the entry.

```bash
crontab -e
~
* * * * * SYMFONY_LOG_DIR=$HOME/GitHub/symfony-scripts/app/var/log /usr/local/libexec/symfony-scripts/sw-symfony-var-logs.sh --dry-run 2>&1 | logger -t symfony-scripts-sw-symfony-var-logs

journalctl -u cron -f
journalctl -t symfony-scripts-sw-symfony-var-logs -f
```

### Services

* Check services list

```bash
cat /etc/services

service --status-all
```

#### anacron

* Disable anacron

```bash
sudo vi /etc/anacrontab

# These replace cron's entries
#1      5       cron.daily      run-parts --report /etc/cron.daily
#7      10      cron.weekly     run-parts --report /etc/cron.weekly
#@monthly       15      cron.monthly    run-parts --report /etc/cron.monthly

sudo systemctl disable anacron
```

#### apport

* Disable apport

```bash
sudo vi /etc/default/apport
~
enabled=0

sudo systemctl disable apport
```

#### unattended-upgrades

* Disable unattended-upgrades

```bash
sudo systemctl disable unattended-upgrades

sudo apt remove --purge unattended-upgrades
```

### backup

* Create a directory for backups

```bash
sudo mkdir -p /raid6/backup
```

* Create the shell script

```bash
sudo vi /root/backup.sh

#!/bin/bash
BACKUP_DIR="/raid6/backup"
FILE_NAME="backup-$(date +%Y%m%d).tar.xz"
tar -cJf "${BACKUP_DIR}/${FILE_NAME}" /home
```

```bash
sudo chmod 750 /root/backup.sh
sudo ls -l /root/backup.sh
```

#### Power

* Monitor

```bash
# Display
gsettings set org.gnome.desktop.session idle-delay 0
```

* Disable Suspend

```bash
# AC Power
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'

# Battery
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
```

* System

```bash
# System
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```
