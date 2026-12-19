# Dev Environment

## Platform

* Mac - MacOS

### Security

* Gatekeeper — application execution policy

```bash
spctl --status
```

* System Integrity Protection (SIP) — read from Recovery if disabled

```bash
csrutil status
```

* FileVault — full-disk encryption status

```bash
fdesetup status
```

### Users

* Default file creation mask (zsh login shell)

```bash
grep -qsF "umask 022" ~/.zprofile || printf '# Default File Creation Mask\numask 022\n' >> ~/.zprofile
```

* Group membership (read-only)

```bash
id -Gn "${USER}"

dscl . -read "/Users/${USER}" NFSHomeDirectory PrimaryGroupID
```

> Do not delete accounts on macOS. System daemons use `_`-prefixed accounts managed by
> Directory Service — removing them can break the OS.

### Claude account

> Criteria belong to `~/.claude` (`scripts/deploy/dev/mac/os/security/ABSTRACT.md`, Claude account section) — 2026-12-18.

* The login lives in the Keychain (`~/.claude/.credentials.json` `0600` only as a fallback).
* **No Claude Code managed policy is deployed on macOS** — neither this repository nor `~/.claude` installs one, unlike Linux
  and WSL; Remote Control follows user settings. Aligning it would widen remote control exposure, so it stays a user decision.
* An `admin` member opens `sudo` with the account password. `setDocker`'s `usermod -aG docker` exists only on the Linux branch.
* The permission-rule and rule points of the ubuntu tree's Claude account section apply here too.
* Check: `../status.sh` `>>>> Accounts` (groups, home and `~/.claude` modes, fallback credential file, managed policy — read-only).

## Reference

* [spctl](https://ss64.com/mac/spctl.html)
* [csrutil](https://ss64.com/mac/csrutil.html)
* [fdesetup](https://ss64.com/mac/fdesetup.html)
