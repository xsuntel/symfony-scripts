# Scripts - Deploy - Prod - AWS (Amazon Web Services) - ECS

## Prod Environment

## Platform

* Container - `scripts/containers/prod/Dockerfile` (`php:8.5-fpm-alpine`)
  * Inside the image : PHP-FPM, Nginx, Supervisor (Messenger workers)
  * External services (not in the image) : Redis, PostgreSQL, RabbitMQ — point `REDIS_HOST`, `POSTGRES_HOST` and
    `RABBITMQ_HOST` at managed services or separate hosts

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

## Deployment

* Deploy this project

```bash
./scripts/deploy/prod/aws/ecs/deploy.sh
```

> Known gap: `deploy.sh` builds no image (`setDocker` is commented out) and has no ECS deploy step yet —
> `setProvider` only sources the AWS CLI / S3 helpers (`scripts/deploy/prod/aws/base/`). Build the image with
> `scripts/containers/prod/deploy.sh` and register the ECS task by hand.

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

### Server

* Cloud
  * AWS (Amazon Web Services)
    * [Amazon ECS](https://aws.amazon.com/ecs/)

  * AWS Codecommit
    * [Troubleshooting the credential helper](https://docs.aws.amazon.com/codecommit/latest/userguide/troubleshooting-ch.html)
