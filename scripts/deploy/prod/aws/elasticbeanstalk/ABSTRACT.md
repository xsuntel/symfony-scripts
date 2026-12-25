# Scripts - Deploy - AWS (Amazon Web Service) - Elastic Beanstalk

## Prod Environment

## Platform

* AWS Elastic Beanstalk - PHP platform (Amazon Linux, not Ubuntu) — `ebextensions/app_prod.yml` sets
  `default_platform: …platform/PHP`, region `ap-northeast-2`
  * Config files in this folder : `ebextensions/app_dev.yml`, `ebextensions/app_prod.yml`, `ebextensions/composer.config`
    (not read by `deploy.sh`; copy them into the application bundle by hand)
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

## Deployment

* Deploy this project

```bash
./scripts/deploy/prod/aws/elasticbeanstalk/deploy.sh
```

> Known gap: `deploy.sh` only builds the app on this machine (`_deployment.sh` in `setBuild`). It uploads nothing to Elastic
> Beanstalk — the AWS CLI / S3 helper calls in `setProvider` are commented out, and so is the asset build. Create and
> deploy the application version by hand.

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
    * [Elastic Beanstalk](https://aws.amazon.com/ko/elasticbeanstalk)

  * AWS Codecommit
    * [Troubleshooting the credential helper](https://docs.aws.amazon.com/codecommit/latest/userguide/troubleshooting-ch.html)
