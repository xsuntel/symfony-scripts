# Scripts - Docker Containers

## Platform

* Linux
* Mac - MacOS
* Windows

## Project

### Docker - Containers

* App : PHP-FPM + Nginx + Supervisor (single container, port 8080)

### Configuration

```bash
vi ./scripts/containers/test/.env.prod.local
```

This file is not in Git (`**/.env.*.local` in `.gitignore`), so create it first — `deploy.sh setBuild()` stops when it is
missing. `setBuild()` copies it to `app/.env.prod.local`.

> ⚠️ Unlike the prod run, the test run does **not** execute `composer dump-env prod`, and `/.dockerignore` keeps
> `app/.env.*.local` out of the image. The values below therefore do not reach the test container — see
> `scripts/containers/test/CLAUDE.md`.

```dotenv
# ----------------------------------------------------------------------------------------------------------------------
# Symfony Framework - Prod Environment                                   https://symfony.com/doc/current/deployment.html
# ----------------------------------------------------------------------------------------------------------------------
# The app container joins the dev compose network (`--net symfony_back-end`), so these hosts are the
# Compose container names: ${DOCKER_CONTAINER_NAME}-<service>-${DOCKER_ENVIRONMENT}, which
# scripts/containers/dev/docker-compose.env defaults to symfony / dev.

# >>>> Cache - Redis
REDIS_HOST=symfony-redis-dev                                                            # <<<< Container's Name or IP
REDIS_PORT=6379

# >>>> Database - PostgreSQL
POSTGRES_HOST=symfony-postgres-dev                                                      # <<<< Container's Name or IP
POSTGRES_PORT=5432

# >>>> Message - RabbitMQ
RABBITMQ_HOST=symfony-rabbitmq-dev                                                      # <<<< Container's Name or IP
RABBITMQ_PORT=5672

# >>>> Server - Nginx
NGINX_SCHEME=http
NGINX_HOST=127.0.0.1
NGINX_PORT=8080
```

> ⚠️ This is the **local end-to-end test** topology, which is why it points at the dev containers.
> Real deployments inject these as secrets — Secret Manager on Cloud Run, Secrets Manager/SSM on ECS.
> Never commit real credentials to this file.

### Deployment

The dev compose stack must be running first — `deploy.sh` attaches the container to the
`symfony_back-end` network that it creates.

```bash
./scripts/containers/test/deploy.sh
```

The script frees the published port, builds the app on the host (`composer install` **with** the dev
packages, `asset-map:compile`), builds the image, runs it, polls the container health check,
then reports `php-fpm -t`, `nginx -t` and `supervisorctl status`.

The published host port is `DOCKERFILE_LOCALHOST_PORT` (from `.env.app`). It is **required** — there is
no default; `deploy.sh` stops if it is unset — and is used consistently by the port-freeing, publishing
and verification steps. The container itself always listens on 8080.

### Verification

```bash
docker exec app-php-prod supervisorctl status      # the test run uses the same container name as prod
#   php-fpm, nginx, messenger-consume_00, messenger-consume_01 --> all RUNNING

curl -fsS "http://127.0.0.1:${DOCKERFILE_LOCALHOST_PORT}/healthcheck.php"
```

## Reference

### Tools

* [Release notes](https://docs.docker.com/desktop/release-notes/)
* [Docker Desktop](https://www.docker.com/products/docker-desktop/)
* [Symfony deployment](https://symfony.com/doc/current/deployment.html)
