# Scripts - Deploy - Hostinger - VPS

## Prod Environment

## Platform

* Linux - [Ubuntu Server](https://ubuntu.com/download/server/)
  * App : PHP
  * Cache : Redis
  * Database : PostgreSQL
  * Message : RabbitMQ
  * Server : Nginx

## Project

### App - Symfony Framework

> **Ported 2026-12-16** — The procedure below is the operations guide for the bare-metal production entry points
> (`deploy.sh` and `status.sh`). They moved to this path from another `prod/` subtree on the same day and were
> byte-identical at that point. Only the path changed, to `prod/hostinger/vps/`. Every value is a placeholder
> (`'!ChangeMe!'` and `{password}` are examples from the original); do not write real values in this file. The old name
> in the entry points' header comments was changed to `Hostinger - VPS` later that day.

* Create APP_SECRET

```bash
openssl rand -hex 32
```

* Set the production values on the server only

> In a Symfony app, `app/.env.prod` is a **tracked file**, so do not put values in it (root `CLAUDE.md`,
> "Secrets & Configuration"). Set them on the server only: write them to `app/.env.prod.local` (ignored through
> `**/.env.*.local` in `.gitignore`) or store them with `secrets:set --env=prod`. Step C of the deployment
> (`composer dump-env prod` in `scripts/bundle/app/symfony/config/_deployment.sh`) also merges `.env.prod.local` when it
> generates `.env.local.php`.

```bash
cd app && vi .env.prod.local

# ----------------------------------------------------------------------------------------------------------------------
# Bundle
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Cache - Redis
REDIS_HOST=
REDIS_PORT=6379

# >>>> Database - PostgreSQL
POSTGRES_VERSION=16
POSTGRES_HOST=
POSTGRES_PORT=5432
POSTGRES_DB=
POSTGRES_USER=
POSTGRES_PASSWORD=

# >>>> Message - RabbitMQ
RABBITMQ_HOST=
RABBITMQ_PORT=5672
RABBITMQ_USER=                         # not guest — guest/guest may only connect from localhost
RABBITMQ_PASSWORD=

# >>>> Server - Nginx
NGINX_SCHEME=http
NGINX_HOST=
NGINX_PORT=

# >>>> Utility - Mailer
MAILER_HOST=
MAILER_PORT=
```

### Database - PostgreSQL

* Configure the database

> The default login on a Hostinger VPS is `root`, so `sudo` does not ask for a password (it asks only when you log in
> with a regular account). **Do not create the app account as a `superuser`** — give it only `createdb`.
> `scripts/bundle/app/symfony/console/database.sh` creates the database of each Doctrine connection with
> `doctrine:database:create`, and the account becomes the owner of the databases it creates.

```bash
[root@localhost] sudo -i -u postgres

postgres@localhost:~$ psql
psql (xx.y)
Type "help" for help.

postgres=# create user symfony password '!ChangeMe!' createdb;
CREATE ROLE
postgres=# \du
                                   List of roles
 Role name |                         Attributes                         | Member of
-----------+------------------------------------------------------------+-----------
 postgres  | Superuser, Create role, Create DB, Replication, Bypass RLS | {}
 symfony   | Create DB                                                  | {}

postgres=# \q

```

* Change the user's password

```bash
sudo -i -u postgres

postgres@localhost:~$ psql
psql (xx.y)
Type "help" for help.

postgres=# alter user {user_name} with password '{user_password}';

postgres=# \q

```

## Hostinger VPS

> The full criteria and the runbook are not in this repository. They are in the products-app and products-ai
> repositories: `.claude/rules/tools-hostinger-vps-rule.md` and `.claude/docs/tools-hostinger-vps-docs.md`.
> This section covers only the three points that are easy to miss before a deploy. Do not write values or tokens in this
> file.

* **There are two firewalls** — a port is open only when **both** the hPanel firewall and `ufw` allow it. Open only
  80, 443 and SSH to inbound traffic (PostgreSQL, Redis and RabbitMQ run on the same host, so keep them closed).
  Add the SSH allow rule **before** you turn on the hPanel firewall or replace its whole rule set.
* **`deploy.sh` does not enable ufw** — the `Firewall :` line shows the `Status:` value of `ufw status` (since
  2026-12-17; before that it showed the service state, so a disabled ufw also appeared as `active`). When the value
  is not `active`, the script only prints `[ WARN ]`. Allow the SSH port in both ufw and hPanel, then run
  `sudo ufw enable` yourself.
* **Take a snapshot right before a risky deploy** — each VPS holds one snapshot, a new one overwrites it, and it
  expires after one day. Restoring it rolls back the whole server. Separately from the snapshot, keep copies of
  database dumps and uploads **off the server**.

## Deployment

> ⚠️ **Not yet run on a real host from this repository** (2026-12-23). The `source_file` calls of the port were replaced
> with the inline `if [ -f … ]` guard and `_opcache.sh` was added; so far this passed only static checks and a dry run
> with stubbed commands. Take a snapshot before the first deploy, and prepare two things:
>
> * **Supervisor** — `deploy.sh` does not install it in prod. Install the package and `messenger-consume.conf` by hand
>   first (`scripts/bundle/server/supervisor/ABSTRACT.md`), or the Messenger worker step fails and the run goes on.
> * **Front-end assets** — both `_assetmapper.sh` and `_webpack.sh` are commented out in `setBuild`. Enable exactly one
>   when the app needs an asset build.

* Deploy this project

```bash
./scripts/deploy/prod/hostinger/vps/deploy.sh
```

* Check status

```bash
./scripts/deploy/prod/hostinger/vps/status.sh
```

### Console

* Cache

```bash
./scripts/bundle/app/symfony/console/cache.sh
```

* Migrations

```bash
./scripts/bundle/app/symfony/console/database.sh
```

## Security

**The Hostinger platform layer (hPanel firewall, DDoS filtering, backups) does not replace OS hardening** — the
packages, accounts, `ufw` and services on top of the OS are the responsibility of this repository.

**The production deployment has no security hardening step.** No lifecycle function in `deploy.sh` sources a `security/`
module; hardening is wired only in the dev trees. `[Verified]` 2026-12-22 [Bash: `grep -c 'security/' deploy.sh` → 0]
(Dev wiring on 2026-12-22: `dev/windows/wsl` sources `_directories`, `_files` and `_users`; `dev/linux/ubuntu` sources
only `_apparmor`; `dev/mac/os` sources none, because its `_users` block is commented out.)

### Do not reuse the dev modules as they are

The three dev `security/` modules below are written to run **only inside an `ENVIRONMENT_NAME == dev` guard**, and
their content assumes a development machine. Both `dev/windows/wsl/security/` and `dev/linux/ubuntu/security/` have
modules with these names. `[Verified]` 2026-12-22 (one such guard in each of the six files)

| Module | Why it cannot be used in prod as is |
| --- | --- |
| `_users.sh` | Deletes unused system accounts — a production server has a different set of installed packages, so the list must be defined again |
| `_files.sh` | Cleans up rotated logs and the journal — in production the **retention period is an audit requirement**, so the deletion policy must be set separately (the Ubuntu version only prints a header and deletes nothing) |
| `_directories.sh` | Sets modes on the account databases and cron — this one follows the CIS Benchmarks, so it is valid in production too |

So only `_directories.sh` is a candidate for reuse. The other two must be rewritten for production.

### Where to add hardening

If hardening is added to the deployment pipeline, it goes **before `setBuild()`** and handles only the OS level,
because `_permissions.sh` is the single authority on the app's `var/` permissions (`scripts/CLAUDE.md`,
"SoT Alignment").

> ⚠️ This document **only records the gap; it does not close it.** Running `userdel` or deleting logs on a
> production server without verification is riskier than the current state, so introduce hardening in a separate,
> reviewed change.

## Reference

* [Ubuntu Server](https://ubuntu.com/download/server/)
* [Hostinger VPS documentation](https://docs.hostinger.com/vps/overview)
