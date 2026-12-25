# Scripts - Console Commands

## Cache - Redis

`_install.sh` installs Redis on the host (Linux: apt + `systemctl enable`; macOS: `pecl install redis` + Homebrew
`redis`) and, on Linux, copies `redis_${ENVIRONMENT_NAME}.conf` (`redis_dev.conf` / `redis_prod.conf`) over
`/etc/redis/redis.conf`. The third file in this folder, `redis.conf`, is referenced by no script. The dev Docker
stack uses its own `scripts/containers/dev/cache/redis/etc/redis.conf`.

* Linux - Ubuntu

```bash
sudo snap install redisinsight
```

### Connect

* Host and port (loopback dev stack shown — use the remote host's address otherwise)

```bash
redis-cli -h 127.0.0.1 -p 6379
```

* Information

```bash
redis-cli info
```

* help

```bash
redis-cli help
```

* Monitoring

```bash
redis-cli monitor
```

#### CRUD

* Keys

```bash
keys *{keyword}*
```

* Value

```bash
get {key}
```

```bash
mget {key} {key} ...
```

* Delete

```bash
del {key}
```

```bash
flushall
```

## Tools

* [Redis Insight](https://redis.io/insight/)
