# Dev Environment

## Platform

* Linux - Ubuntu Desktop

### Scripts in this folder

All four are opt-in from `../deploy.sh` `setPlatform` (commented out by default). Install and purge go through the
`apt_install_packages` / `apt_purge_packages` helpers in `scripts/_abstract.sh`.

| Script | What it does |
| --- | --- |
| `_base.sh` | Installs `curl git wget unzip net-tools ibus-hangul shfmt shellcheck`; purges `kdump-tools crash kexec-tools`, `gnome-mahjongg gnome-sudoku aisleriot tss speech-dispatcher` and the `evolution*` packages; disables every user GNOME Shell extension (`gnome-shell-extension-tool -d`, then `disable-user-extensions true`) |
| `_network.sh` | Stops and disables `sshd`; purges `openssh-server telnet telnetd ldap-utils openvpn` and `putty putty-tools nmap remmina modemmanager amagent` |
| `_remote_desktop.sh` | Purges `gnome-remote-desktop`, removes its account through `userdel_accounts`, and masks the `SettingsDaemon.Sharing` user unit |
| `_ubuntu_pro.sh` | Purges `ubuntu-advantage-pro ubuntu-advantage-tools unattended-upgrades` |

The `Smartcard` / `Wacom` masks below are scripted in `../environment/_booting.sh`, and the `Sharing` mask in
`_remote_desktop.sh`; the `.desktop` edits are manual. Note: current GNOME replaced `gnome-shell-extension-tool`
with `gnome-extensions` — `_base.sh` still calls the old tool.

### Packages

#### snap

* Update snap-store

```bash
sudo killall snap-store

sudo snap refresh
```

#### gsd

* Disable gsd-sharing

```bash
sudo vi /etc/xdg/autostart/org.gnome.SettingsDaemon.Sharing.desktop
~
X-GNOME-Autostart-enabled=false
X-GNOME-Autostart-Notify=false
X-GNOME-AutoRestart=false

systemctl --user status org.gnome.SettingsDaemon.Sharing.service

systemctl --user mask org.gnome.SettingsDaemon.Sharing.service
```

* Disable gsd-smartcard

```bash
sudo vi /etc/xdg/autostart/org.gnome.SettingsDaemon.Smartcard.desktop
~
X-GNOME-Autostart-enabled=false
X-GNOME-Autostart-Notify=false
X-GNOME-AutoRestart=false

systemctl --user mask org.gnome.SettingsDaemon.Smartcard.service
```

* Disable gsd-wacom

```bash
sudo vi /etc/xdg/autostart/org.gnome.SettingsDaemon.Wacom.desktop
~
X-GNOME-Autostart-enabled=false
X-GNOME-Autostart-Notify=false
X-GNOME-AutoRestart=false

systemctl --user mask org.gnome.SettingsDaemon.Wacom.service
```
