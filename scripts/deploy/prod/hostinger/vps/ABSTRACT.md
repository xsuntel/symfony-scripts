# Scripts - Deploy - Hostinger - VPS

## Prod Environment

## Platform

* Linux - [Ubuntu Server](https://ubuntu.com/download/server/)
  * App : PHP
  * Cache : Redis
  * Database : PostgreSQL
  * Message : RabbitMQ
  * Server : Nginx

## Project

### App - Symfony Framework

> **2026-12-16 이식** — 이 아래 절차는 같은 날 다른 `prod/` 하위 트리에서 이 경로로 옮겨진 운영 베어메탈 진입점(`deploy.sh`·`status.sh` — 옮길 때 바이트 동일)의
> 운영 문서를 옮긴 것이다. 경로만 `prod/hostinger/vps/`로 바꿨고, 값은 전부 플레이스홀더다(`'!ChangeMe!'`·`{password}`는 원문 예시) —
> 실제 값은 이 파일에 적지 않는다. 진입점 헤더 주석의 옛 표기는 같은 날 뒤이어 `Hostinger - VPS`로 고쳐졌다.

* Create APP_SECRET

```bash
# Ubuntu Server에는 macOS의 md5가 없다 — md5sum
date | md5sum
```

* Set the production values on the server only

> `app/.env.prod`는 **추적되는 파일**이라 값을 넣지 않는다(`.claude/rules/app-php-symfony-06-configuration-env-vars-rule.md`).
> 값은 서버에서만 `app/.env.prod.local`(`.gitignore`의 `**/.env.*.local` 대상)에 적거나 `secrets:set --env=prod`로 둔다 —
> `deploy.sh`의 B 단계(`composer dump-env prod`)가 `.env.prod.local`까지 합쳐 `.env.local.php`를 만든다.

```bash
cd app && vi .env.prod.local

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
RABBITMQ_USER=guest
RABBITMQ_PASSWORD=guest

# >>>> Server - Nginx
NGINX_SCHEME=http
NGINX_HOST=
NGINX_PORT=

# >>>> Utility - Mailer
MAILER_HOST=
MAILER_PORT=
```

### Database - PostgreSQL

* Configure the database

> Hostinger VPS의 기본 로그인은 `root`라 `sudo` 비밀번호 프롬프트가 나오지 않는다(일반 계정으로 접속했을 때만 나온다).
> 앱 계정은 **`superuser`로 만들지 않는다** — `scripts/bundle/app/symfony/console/database.sh`가 커넥션 7개의 DB를
> `doctrine:database:create`로 만들므로 `createdb`만 준다(만든 DB의 소유자가 된다).

```bash
[root@localhost] sudo -i -u postgres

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

postgres@localhost:~$ psql
psql (xx.y)
Type "help" for help.

postgres=# alter user {user_name} with password '{user_password}';

postgres=# \q

```

## Hostinger VPS

> 판정 SoT는 `.claude/rules/tools-hostinger-vps-rule.md`, 절차·형태 참고 명령은 `.claude/docs/tools-hostinger-vps-docs.md`다.
> 아래는 배포 전에 놓치기 쉬운 셋만 적는다. 값과 토큰은 이 파일에 적지 않는다.

* **방화벽은 두 겹이다** — hPanel 방화벽과 `ufw`를 **둘 다** 통과해야 포트가 열린다. 외부 인바운드는 80·443과 SSH만 연다
  (PostgreSQL·Redis·RabbitMQ는 같은 호스트라 열지 않는다). hPanel 방화벽을 켜거나 규칙을 통째로 바꾸기 **전에** SSH 허용 규칙을 먼저 둔다.
* **`deploy.sh`는 ufw를 켜지 않는다** — `Firewall :` 줄은 `ufw status`의 `Status:` 값이고(2026-12-17부터 — 그 전에는 서비스 상태라
  꺼진 ufw도 `active`로 찍혔다), `active`가 아니면 `[ WARN ]`만 낸다. SSH 포트를 ufw·hPanel 양쪽에 허용한 뒤 `sudo ufw enable`을 직접 실행한다.
* **위험한 배포 직전에 스냅샷을 찍는다** — VPS당 1개·덮어쓰기·1일 뒤 만료이고, 복원은 서버 전체를 되돌린다.
  DB 덤프·업로드는 스냅샷과 별개로 **서버 밖에** 사본을 둔다.

## Deployment

* Deploy this project

```bash
./scripts/deploy/prod/hostinger/vps/deploy.sh
```

* Check status

```bash
./scripts/deploy/prod/hostinger/vps/status.sh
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

## Security

**Hostinger 플랫폼 계층(hPanel 방화벽 · DDoS 필터링 · 백업)은 OS 하드닝을 대체하지 않는다** — OS 위
패키지·계정·`ufw`·서비스는 이 저장소의 책임이다(`.claude/rules/tools-hostinger-vps-rule.md` `## 1`).

**운영 배포에는 보안 하드닝 단계가 없다.** `deploy.sh`의 어느 lifecycle 함수도
`security/` 모듈을 소싱하지 않는다 — 하드닝은 dev 트리에만 배선돼 있다. `[검증됨]` 2026-12-16 [Bash: `grep -n 'security/' deploy.sh` → 0건]
(2026-12-16 dev 쪽 배선: `dev/windows/wsl` `_directories`·`_files`·`_users` · `dev/linux/ubuntu` `_apparmor` 하나 · `dev/mac/os` `_users` 하나)

### dev 모듈을 그대로 가져오지 않는다

dev `security/`의 세 모듈은 **`ENVIRONMENT_NAME == dev` 가드 안에서만** 동작하도록
작성돼 있고, 내용도 개발 머신을 전제한다. 이 절이 처음 가리킨 `dev/linux/ubuntu/security/`의 세 모듈은
**2026-12-16 현재 이 저장소에 모듈 없음**(`dev/linux/ubuntu/security/ABSTRACT.md` — 호스트 공통 대응 모듈은 `~/.claude`의 같은 경로가 배포한다)이고, 이 저장소에서 같은 이름의 모듈은 `dev/windows/wsl/security/`에 있다
`[검증됨]` 2026-12-16(세 파일 모두 그 가드 1곳):

| 모듈 | prod 에 그대로 쓸 수 없는 이유 |
| --- | --- |
| `_users.sh` | 미사용 시스템 계정 삭제 — 운영 서버는 설치 패키지 구성이 달라 목록을 다시 정해야 한다 |
| `_files.sh` | 회전 로그·저널 정리 — 운영에서는 **보존 기간이 감사 요건**이라 삭제 정책을 따로 정해야 한다 |
| `_directories.sh` | 계정 DB·cron 모드 — 이쪽은 CIS 기준이라 운영에도 그대로 유효하다 |

즉 `_directories.sh`만 재사용 후보이고, 나머지 둘은 운영용으로 다시 써야 한다.

### 도입할 때의 순서

배포 파이프라인에 넣는다면 **`setBuild()` 이전**이다 — 앱 트리 권한은 `_permissions.sh`가
소유하므로(`.claude/rules/app-php-symfony-71-deployment-rule.md`) 그보다 앞에서 OS 레벨만 다룬다.

> ⚠️ 이 문서는 **격차를 기록할 뿐 해소하지 않는다.** 운영 서버에 `userdel`·로그 삭제를 검증 없이
> 돌리는 것이 지금 상태보다 위험하므로, 도입은 별도 검토 변경에서 한다.

## Reference

* [Ubuntu Server](https://ubuntu.com/download/server/)
* [Hostinger VPS documentation](https://docs.hostinger.com/vps/overview)
