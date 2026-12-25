# Scripts - Console Commands

## Database - PostgreSQL

`_install.sh` installs PostgreSQL from the distro archive on Linux, WSL2 included (`systemctl enable` / `start`);
the macOS branch only prints a header. The server version is whatever the Ubuntu archive ships — the dev Docker stack pins
`POSTGRES_VERSION` separately (`scripts/containers/dev/docker-compose.env`).

### Connect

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

### Database

* Delete

```bash
postgres=# \l

postgres=# drop database {name};
```

* Rename

```bash
postgres=# \l

postgres=# ALTER DATABASE {old_name} RENAME TO {new_name};
```
