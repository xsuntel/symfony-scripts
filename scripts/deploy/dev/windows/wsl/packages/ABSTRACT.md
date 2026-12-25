# Dev Environment

## Platform

* Windows 11 - WSL2 (Ubuntu)

### Scripts in this folder

All three are **active** in `../deploy.sh` `setPlatform`. Install and purge go through the `apt_install_packages` /
`apt_purge_packages` helpers in `scripts/_abstract.sh`.

| Script | What it does |
| --- | --- |
| `_base.sh` | Installs `curl git wget unzip net-tools lsof shfmt shellcheck` (no `ibus-hangul`, no GNOME cleanup — see `../CLAUDE.md`) |
| `_network.sh` | Stops and disables `sshd`; purges `openssh-server telnet telnetd sssd sssd-common ldap-utils openvpn` and `putty putty-tools nmap remmina modemmanager amagent` |
| `_ubuntu_pro.sh` | Purges `ubuntu-advantage-pro ubuntu-advantage-tools unattended-upgrades` |

### Packages

#### snap

* Refresh snap packages

```bash
sudo snap refresh
```
