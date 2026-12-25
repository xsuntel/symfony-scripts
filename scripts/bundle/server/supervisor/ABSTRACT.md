# Scripts - Console Commands

## Server - Supervisor

`_install.sh` acts only on **Linux in dev**: it installs `supervisor` and, when absent, copies
`conf.d/messenger-consume.conf` to `/etc/supervisor/conf.d/`, substituting `__PROJECT_PATH__` and `__RUN_USER__`.
The program runs 4 `messenger:consume --all --memory-limit=4096M` processes with `autostart=false`.

Known gap: the Lightsail, NCloud compute, office and Hostinger prod deploys source this script (a no-op in prod) and
later run `scripts/bundle/app/symfony/config/_messenger.sh`, which calls `supervisorctl`. On those hosts install
Supervisor and the program file by hand first. `_install.sh` and `_messenger.sh` call `supervisorctl` without `sudo`,
but the packaged socket is root-only (`chmod=0700`), so for a non-root deploy user those calls fail and the script
goes on. The container image uses its own worker config
(`scripts/containers/prod/server/supervisor/`: `--time-limit=3600 --memory-limit=256M`).

### Connect

* CLI

```bash
sudo supervisorctl status
sudo supervisorctl reread && sudo supervisorctl update
sudo supervisorctl start "messenger-consume:*"
sudo supervisorctl stop "messenger-consume:*"
```

## Tools

* [Supervisor documentation](https://supervisord.org/)
