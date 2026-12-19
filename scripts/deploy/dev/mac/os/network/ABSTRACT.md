# Dev Environment

## Platform

* Mac - MacOS

### Network

* Check hosts

```bash
grep -v '#' /etc/hosts
```

* Append localhost entry (only when missing)

```bash
echo $'\n127.0.0.1 localhost' | sudo tee -a /etc/hosts
```

* Host name

```bash
scutil --get HostName
uname -n
```

* Hardware ports and interfaces

```bash
networksetup -listallhardwareports

ifconfig
```

* Routing and DNS

```bash
netstat -rn

scutil --dns
```

### Firewall

* Application Firewall — global state (read-only)

```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
```

* Application Firewall — allowed applications

```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --listapps
```

* Port exposure (2026-12-18): neither this repository nor `~/.claude` deploys a packet filter on macOS, so the Application Firewall is
  the only inbound filter. Apple's guide does not state its default
  (<https://support.apple.com/guide/mac-help/block-connections-to-your-mac-with-a-firewall-mh34041/mac>). With it off, a listener on
  `*` is open to the local network. One such listener is the Symfony CLI proxy on 7080: it relays HTTP and CONNECT to every loopback
  service (measured on Linux; assumed the same here, since it is the same CLI). `../status.sh` lists the TCP listeners beyond loopback
  with the firewall state (read-only).

## Reference

* [scutil](https://ss64.com/mac/scutil.html)
* [networksetup](https://ss64.com/mac/networksetup.html)
