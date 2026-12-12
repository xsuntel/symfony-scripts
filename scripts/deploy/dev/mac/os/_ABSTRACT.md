# Scripts - Deploy

## Dev Environment

## Platform

* Mac - MacOS
  * install

    ```bash
    brew install git
    ```

## Project

### App - Symfony Framework

* Create APP_SECRET

```bash
date | md5
```

* Update default variables in Dev Environment

```bash
vi .env.dev

# ----------------------------------------------------------------------------------------------------------------------
# Symfony Framework - Dev Environment                                    https://symfony.com/doc/current/deployment.html
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Cache
REDIS_HOST=127.0.0.1
REDIS_PORT=6379

# >>>> Database
POSTGRES_HOST=127.0.0.1
POSTGRES_PORT=5432                                                    # POSTGRES_NETWORK_PORT ---> POSTGRES_PORT   5432
POSTGRES_DB={Your default Database}
POSTGRES_USER={Your Name}
POSTGRES_PASSWORD={Your Password}

# >>>> Message
RABBITMQ_VERSION=3.13
RABBITMQ_HOST=127.0.0.1
RABBITMQ_PORT=5672

# >>>> Server
NGINX_HOST=127.0.0.1
NGINX_PORT=8000
```

* Update a part of configurations for twig in dev

```bash
vi {project_directory}/app/config/packages/dev/twig.yaml

when@dev:
  twig:
    debug: true
    cache: ./app/var/cache/dev
    auto_reload: true
    strict_variables: true
```

### Database - PostgreSQL

* Update docker-compose's variables in Dev Environment

```bash
vi {project_directory}/scripts/containers/dev/docker-compose.env

# ----------------------------------------------------------------------------------------------------------------------
# Bundle
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Database - PostgreSQL
POSTGRES_LOCALHOST_PORT=5432
POSTGRES_DB=app
POSTGRES_USER=symfony
POSTGRES_PASSWORD=!ChangeMe!
```

### Server - Localhost

* Symfony Local Server

```bash
vi {project_directory}/scripts/deploy/dev/.symfony.local.yaml

# ----------------------------------------------------------------------------------------------------------------------
# Local Web Server                                                                            PATH : "${PROJECT_PATH}"/app
# ----------------------------------------------------------------------------------------------------------------------
listen-ip: 127.0.0.1

http:
  port: 8000
  document_root: public/
  passthru: index.php
  #p12: ~/.config/symfony-cli/certs/default.p12
  allow_http: true # Prevent auto-redirection from HTTP to HTTPS
  no_tls: true # Use HTTP instead of HTTPS
  daemon: true # Run the server in the background
  use_gzip: true # Toggle GZIP compression
  no_workers: false # Do not start workers
```

> Excerpt of the `http:` block only — the file also defines `proxy:`, `workers:` and `env:`. No script copies it
> into `app/`; `scripts/bundle/app/symfony/config/_server.sh` expects `app/.symfony.local.yaml` and stops without
> it, so copy it there by hand.

## Deployment

* Deploy this project

```bash
./scripts/deploy/dev/mac/os/deploy.sh
```

* Check status

```bash
./scripts/deploy/dev/mac/os/status.sh
```

### Console

* Assets

```bash
./scripts/bundle/app/symfony/console/assets.sh
```

* Cache

```bash
./scripts/bundle/app/symfony/console/cache.sh
```

* Migrations

```bash
./scripts/bundle/app/symfony/console/database.sh
```

* Messenger

```bash
./scripts/bundle/app/symfony/console/message.sh
```

## Reference

* [MacOS](https://www.apple.com/kr/macos)
* [Docker Desktop](https://www.docker.com/products/docker-desktop/)
