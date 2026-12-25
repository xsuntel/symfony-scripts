# Scripts - Deploy - NCloud (Naver Cloud Platform)

## Prod Environment

## Platform

* Linux - [Ubuntu Server](https://ubuntu.com/download/server/)
  * App : PHP
  * Cache : Redis
  * Database : PostgreSQL (not installed by `deploy.sh` — `setPostgreSQL` is commented out; use an external database)
  * Message : RabbitMQ (not installed by `deploy.sh` — `setRabbitMQ` is commented out; use an external broker)
  * Server : Nginx

## Project

* Connect Instance - [Document](https://guide.ncloud-docs.com/docs/ko/server-overview)

```bash
sudo chmod 400 "${KEY_PATH}/{your name}.pem"

ssh -i "${KEY_PATH}/{your name}.pem" root@"{HOST}"
```

* Create SSH Key for [SourceCommit](https://guide.ncloud-docs.com/docs/ko/sourcecommit-use-client)

```bash
ssh-keygen -f ~/.ssh/id_sourcecommit -t rsa -b 2048
#   prompts for a passphrase, then writes ~/.ssh/id_sourcecommit and ~/.ssh/id_sourcecommit.pub

cat ~/.ssh/id_sourcecommit.pub
#   register this public key in the console

vi ~/.ssh/config
```

```text
Host devtools.ncloud.com
User [SSH key registered in the console]
IdentityFile ~/.ssh/id_sourcecommit
HostkeyAlgorithms +ssh-rsa
PubkeyAcceptedAlgorithms +ssh-rsa
```

* User - adduser : ubuntu

```bash
sudo adduser --home /home/ubuntu --uid 2000 --shell /bin/bash ubuntu

sudo usermod -aG sudo ubuntu
```

> Do not add the user to `www-data` — `scripts/bundle/app/symfony/config/_permissions.sh` grants `var/` access with ACLs.

```bash
sudo chage -m 3 -M 100 -W 60 -I 30 -E 2099-12-30 ubuntu

sudo grep ubuntu /etc/shadow
sudo grep ubuntu /etc/passwd

sudo chage -l ubuntu
```

* Group - addgroup : ncloud (optional operator convention — no script uses this group)

```bash
sudo addgroup --gid 3000 ncloud

sudo grep ncloud /etc/group
```

```bash
sudo gpasswd -a ubuntu ncloud
```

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

* Update packages

```bash
cd ~/Downloads

sudo apt update -y
sudo apt install -y curl git wget unzip
sudo apt autoremove -y
```

* Work Directory

```bash
sudo mkdir -p /var/www
sudo mkdir -p /var/www/github
sudo chown -R "${LOGNAME}":"${LOGNAME}" /var/www/github

cd /var/www/github && if [ -d symfony ]; then rm -rf symfony ; fi
```

* Download this project

```bash
git clone https://github.com/xsuntel/symfony-scripts.git symfony

cd symfony   # no bulk chmod: Git restores the tracked executable bits (100755)
```

## Deployment

* Deploy this project

```bash
./scripts/deploy/prod/ncloud/compute/deploy.sh
```

* Check status

```bash
./scripts/deploy/prod/ncloud/compute/status.sh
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

### Server

* Cloud
  * NCloud (Naver Cloud Platform)
  * Solution
    * [WebHosting](https://www.ncloud.com/solution/type/webHosting)
  * System
    * Compute
      * [Server](https://www.ncloud.com/product/compute/server)
    * Developer Tools
      * [SourceCommit](https://guide.ncloud-docs.com/docs/ko/sourcecommit-use-client)
