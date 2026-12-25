# Scripts - Console Commands

## Docker - Command

### Global

* Check information

```bash
docker version
```

* Check information

```bash
docker info
```

```bash
# Dangling images only — the same cleanup _deploy.sh runs.
docker image prune -f
```

> Do **not** use `docker system prune -a --filter "label=purpose=webapp"`: that label is set only by
> `scripts/containers/{prod,test}/Dockerfile`, so it removes the app image whenever its container is stopped and
> cleans nothing from the dev stack.

### Process

* Check information

```bash
docker ps -a
```

```bash
docker ps --filter "id=${CONTAINER_ID}"
```

### Network

* Check information

```bash
docker network ls
```

```bash
docker port "${CONTAINER_ID}"
```

### Image

* Check information

```bash
docker image ls
```

```bash
docker image inspect "${IMAGE_NAME}:${TAG_NAME}"
```

### Container

* Check information

```bash
docker container ls
```

* Check information

```bash
docker logs "${CONTAINER_ID}"
```

### Tools

* Clear containers

```bash
# >>>> Docker - containers down
docker compose \
  -f scripts/containers/dev/docker-compose.yml \
  --project-directory . \
  --env-file .env.app \
  --env-file scripts/containers/dev/docker-compose.env \
  down

# >>>> Docker - containers clear
docker network prune -f

# >>>> Docker - system clear
# docker system prune
```
