# Scripts - Console Commands

## App - Symfony Framework

### Scripts in this folder

Run them from the repository root; each one `cd`s into `app/`.

| Script | Menu / behaviour |
| --- | --- |
| `assets.sh` | `debug` (`debug:asset-map`), `importmap:audit`, `importmap:outdated`, `importmap:update`, `tailwind:build`, `tailwind:watch` — it does not compile (`asset-map:compile` lives in `../config/assets/_assetmapper.sh`) |
| `cache.sh` | Phase script: after the `dev` / `prod` menu it sources the destructive `scripts/_project.sh`, runs `php-cs-fixer` + importmap updates in dev, then `../config/_deployment.sh` and `../config/assets/_assetmapper.sh`; `setDocker` runs a dangling-only `docker image prune -f`; `setTools` sources `../config/_server.sh`, which in dev restarts the Symfony local server (needs `app/.symfony.local.yaml`) |
| `database.sh` | `clear` (wipes `migrations/*`), `create`, `update` (dev only), `migrate`, `validate`, `status` — connection and entity-manager names are read from the DoctrineBundle container parameters |
| `message.sh` | `debug`, `scheduler`, `messenger`, `stats`, `failed`, `remove` (**`messenger:failed:remove --all` — destructive**), `stop` |

### Console

* [Running Commands](https://symfony.com/doc/current/console.html)

```bash
symfony console list
```

#### Debug

* config

```bash
symfony console debug:config
```

* dotenv

```bash
symfony console debug:dotenv
```

* firewall

```bash
symfony console debug:firewall main
```

* autowiring

```bash
symfony console debug:autowiring --all
```

* container

```bash
symfony console debug:container
```

* Router

```bash
symfony console debug:router
```

* Event

```bash
symfony console debug:event-dispatcher

symfony console debug:event-dispatcher kernel.exception

symfony console debug:event-dispatcher Security
```

* Form

```bash
symfony console debug:form
```

* Translation

```bash
symfony console debug:translation ko
```

* Twig

```bash
symfony console debug:twig-component
```

#### Cache

* Console

```bash
symfony console cache:pool:list


symfony console cache:pool:clear --all
```

## Reference

### Tools

* Symfony             - [Console Commands](https://symfony.com/doc/current/console.html)
