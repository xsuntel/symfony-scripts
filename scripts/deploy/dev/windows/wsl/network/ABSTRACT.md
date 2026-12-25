# Dev Environment

## Platform

* Windows 11 - WSL2 (Ubuntu)

WSL2 runs the guest on a lightweight VM whose networking is managed by the Windows host. The physical
NIC, Wi-Fi radio, `netplan`, `NetworkManager`, `ebtables`, and `udev` interface naming that a native
Ubuntu Desktop install would configure **do not apply here**. Those Ubuntu-desktop artifacts were
removed from this tree, except one leftover `journalctl -u NetworkManager` query in `../status.sh`; only host-level
(`/etc/hosts`) configuration remains active in `_base.sh`.

### Networking Mode

WSL2 defaults to NAT. Networking behaviour is controlled from `/etc/wsl.conf` inside the distro and,
for host-wide settings, `%UserProfile%\.wslconfig` on Windows.

```bash
sudo vi /etc/wsl.conf

[boot]
systemd=true

[network]
generateHosts=true
generateResolvConf=true

[interop]
enabled=true
appendWindowsPath=true
```

Apply changes from a Windows terminal:

```bash
wsl --shutdown
```

Port exposure depends on the mode (Microsoft docs, read 2026-12-18 —
<https://learn.microsoft.com/en-us/windows/wsl/networking>, <https://learn.microsoft.com/en-us/windows/wsl/wsl-config>):

- In `nat` (the default), the LAN cannot reach WSL listeners without a `netsh interface portproxy`.
- `localhostForwarding` (default `true`) makes "ports bound to wildcard or localhost in the WSL 2 VM ... connectable from the host via
  `localhost:port`". So a `127.0.0.1` bind inside WSL is not a boundary against Windows processes.
- In `mirrored`, the LAN connects directly and only the Hyper-V firewall filters.

Keep `nat`. For the Symfony proxy on 7080, see the ubuntu tree's `network/ABSTRACT.md` (Port exposure). `../status.sh` prints
`wslinfo --networking-mode` with the listeners beyond loopback (read-only).

### Hosts

WSL2 regenerates `/etc/hosts` on each boot when `generateHosts=true`. `_base.sh` only ensures a
`127.0.0.1 localhost` entry is present for local development; do not hand-maintain this file unless
`generateHosts=false`.

### DNS

With `generateResolvConf=true`, WSL2 writes `/etc/resolv.conf` from the Windows resolver. Disable
generation only if you need to pin custom nameservers.

```bash
resolvectl status --no-pager
```

## Reference

* Microsoft - [WSL Configuration (wsl.conf / .wslconfig)](https://learn.microsoft.com/windows/wsl/wsl-config)
* Microsoft - [WSL Networking](https://learn.microsoft.com/windows/wsl/networking)
