# Scripts - Deploy - Office - Local Server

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

* Create APP_SECRET

```bash
openssl rand -hex 32
```

* Update default variables in Prod Environment

```bash
vi app/.env.prod.local   # read by Symfony in prod; keep real values out of Git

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

* Configure the database — give the app account only `createdb`, never `superuser`: `console/database.sh` creates each
  database with `doctrine:database:create`, and the account owns the databases it creates

```bash
[root@localhost] sudo -i -u postgres
[sudo] password for user: {password}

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
[sudo] password for user: {password}

postgres@localhost:~$ psql
psql (xx.y)
Type "help" for help.

postgres=# alter user {user_name} with password '{user_password}';

postgres=# \q

```

## Deployment

* Deploy this project

```bash
./scripts/deploy/prod/office/server/deploy.sh
```

* Check status

```bash
./scripts/deploy/prod/office/server/status.sh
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

## Reference

* [Ubuntu Server](https://ubuntu.com/download/server/)
