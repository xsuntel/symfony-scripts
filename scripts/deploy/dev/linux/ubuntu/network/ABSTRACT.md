# Dev Environment

## Platform

* Linux - Ubuntu Desktop

### Scripts in this folder

`_base.sh` (opt-in from `../deploy.sh` `setPlatform`) appends `127.0.0.1 localhost` to `/etc/hosts` when no
`localhost` entry exists and, on Ubuntu below 26, sets `net.ipv4.icmp_echo_ignore_all=1` (ignore ping) in the running
kernel. In `/etc/sysctl.conf` it only flips an existing `net.ipv4.icmp_echo_ignore_all=0` line; without that line nothing
is written and the setting is lost at reboot. Everything below is manual.

### Network Devices

#### WiFi

* Update Kernel - /etc/modprobe.d/blacklist.conf

```bash
lsmod

sudo vi /etc/modprobe.d/blacklist.conf
~

# Customize - Network - WiFi
blacklist iwlwifi

sudo dpkg-reconfigure linux-image-$(uname -r)
```

* Remove WiFi

```bash
sudo apt remove --purge wpasupplicant
```

#### Bluetooth

* Check Mac Address

```bash
bluetoothctl

devices
```

* Block Mac Address

```bash
bluetoothctl

block XX:XX:XX:XX:XX:XX
```

* UnBlock Mac Address

```bash
bluetoothctl

unblock XX:XX:XX:XX:XX:XX
```

* Disable Bluetooth

```bash
sudo systemctl disable bluetooth
```

##### Disable

* Update Kernel - /etc/modprobe.d/blacklist.conf

```bash
lsmod

sudo vi /etc/modprobe.d/blacklist.conf
~

# Customize - Bluetooth
blacklist bluetooth

sudo dpkg-reconfigure linux-image-$(uname -r)
```

* Disable Bluetooth

```bash
sudo systemctl disable bluetooth
```

### Network Manager

* Check [NetworkManager](https://manpages.ubuntu.com/manpages/noble/man5/NetworkManager.conf.5.html)

```bash
systemctl status NetworkManager
```

* Edit Interface

```bash
nm-connection-editor
```

```bash
nmcli connection show
```

```bash
nmcli dev status

nmcli dev show
```

```bash
nmcli connection reload
```

* IP Address

```bash
ip route show

ip addr show
```

### Firewall

* Check status

```bash
sudo cat /etc/default/ufw
```

```bash
sudo cat /etc/ufw/sysctl.conf
```

* Check status

```bash
sudo cat /etc/ufw/after.rules
#
# rules.input-after
#
# Rules that should be run after the ufw command line added rules. Custom
# rules should be added to one of these chains:
#   ufw-after-input
#   ufw-after-output
#   ufw-after-forward
#

# Don't delete these required lines, otherwise there will be errors
*filter
:ufw-after-input - [0:0]
:ufw-after-output - [0:0]
:ufw-after-forward - [0:0]
# End required lines

# don't log noisy services by default
-A ufw-after-input -p udp --dport 137 -j ufw-skip-to-policy-input
-A ufw-after-input -p udp --dport 138 -j ufw-skip-to-policy-input
-A ufw-after-input -p tcp --dport 139 -j ufw-skip-to-policy-input
-A ufw-after-input -p tcp --dport 445 -j ufw-skip-to-policy-input
-A ufw-after-input -p udp --dport 67 -j ufw-skip-to-policy-input
-A ufw-after-input -p udp --dport 68 -j ufw-skip-to-policy-input

# don't log noisy broadcast
-A ufw-after-input -m addrtype --dst-type BROADCAST -j ufw-skip-to-policy-input

# don't delete the 'COMMIT' line or these rules won't be processed
COMMIT
```

#### Port exposure (2026-12-18)

The criteria and the measured host table live in `~/.claude` (`scripts/deploy/dev/linux/ubuntu/network/ABSTRACT.md`, port exposure
section), which also owns ufw. This repository opens these listeners:

| Listener | Opened by | Bind |
| --- | --- | --- |
| Symfony local server | `scripts/bundle/app/symfony/config/_server.sh` (`symfony local:server:start`) | `127.0.0.1` — the CLI default ("By default, projects are accessible at a random port on the `127.0.0.1` local IP") |
| Redis · PostgreSQL · RabbitMQ · MySQL · MongoDB · pgAdmin | `scripts/containers/dev/docker-compose.yml` `ports:` | `127.0.0.1:` prefix |
| App container | `scripts/containers/{test,prod}/deploy.sh` `docker run -p` | `127.0.0.1:` prefix |

> ⚠️ Docker-published ports skip ufw — "effectively ignoring your firewall configuration"
> (<https://docs.docker.com/engine/network/packet-filtering-firewalls/>) — so the `127.0.0.1:` prefix is the only boundary. Never drop it.
>
> The Symfony CLI proxy (`symfony proxy:start`, port 7080) binds `*` and has no bind option. One proxy serves every project on the host.
> It relays HTTP and CONNECT to every loopback service: in a 2026-12-18 test on this host, Redis answered `+PONG` through it. So while it
> runs, the `127.0.0.1` binds above are not a boundary, and only the host firewall keeps the LAN out. This repository does not start the
> proxy, but products-ai and products-app do.
>
> - Stop it with `symfony proxy:stop` when `.wip` domains are not in use.
> - Do not pass `--allow-all-ip` or `--listen-ip 0.0.0.0` to the local server.
>
> Check: the `../status.sh` network section prints the full `ss -Hltnp` list and a `>>>> Listeners - beyond loopback` summary. Tcp6 rows
> have been included since 2026-12-18; before that, `grep -v tcp6` hid `*:7080` and `*:3389`.

#### SSH

```bash
sudo vi ~/.ssh/config

Host *
    ServerAliveInterval 60
    ServerAliveCountMax 3
    TCPKeepAlive yes
```

```bash
sudo vi /etc/ssh/sshd_config
~
PermitRootLogin no
```
