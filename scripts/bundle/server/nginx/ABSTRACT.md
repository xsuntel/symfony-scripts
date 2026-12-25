# Scripts - Console Commands

## Server - Nginx

`_install.sh` acts only on **Linux in prod**: it stops, disables and **purges** Apache when present, deletes
`/var/www/html` and every file in `/etc/nginx/sites-{available,enabled}/`, installs Nginx, copies
`nginx.conf` and `conf.d/symfony.conf` into `/etc/nginx/` (resolving the PHP-FPM socket from `PHP_VERSION`), sets
the log permissions (`/var/log/nginx` `root:adm 0755`, files `www-data:adm 0640`), validates with `nginx -t`, then
starts or reloads the service. Symfony `var/` permissions are set by
`scripts/bundle/app/symfony/config/_permissions.sh`, not here. Local development uses the Symfony CLI server, and the
container image ships its own Nginx config (`scripts/containers/prod/server/nginx/`).

### Connect

* CLI

```bash
sudo nginx -t
sudo systemctl status nginx
sudo systemctl reload nginx
```

## Tools

* [Nginx documentation](https://nginx.org/en/docs/)
