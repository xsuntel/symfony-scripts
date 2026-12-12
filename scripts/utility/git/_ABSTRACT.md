# Scripts - Console Commands

## Git - Config

### Global

* Update default branch

```bash
git config --global user.name "Your Name"
git config --global user.email "you@examle.com"

git config --global init.defaultBranch main
git config --global credential.helper store

git config --global --list
```

### Local

* Update Configuration

```bash
git config --local core.editor vi
git config --local core.autocrlf input   # Linux · macOS — WSL2 is true (see ./_config.sh)
git config --local color.ui true
git config --local diff.ui auto
git config --local format.pretty oneline
git config --local pull.rebase true
git config --local push.default simple

git config --local --list
```

* Reset password

```bash
git config --local --unset credential.helper
```

* Check global configurations

```bash
git config --local credential.helper store
```

#### Branch

* Move

```bash
git branch
git switch {branch_name}
```

* Rename

```bash
git branch
git branch -m {old_branch_name} {new_branch_name}
```

* Delete

```bash
git branch
git branch -d {branch_name}
```

## Project 표준 운영 프로세스 (데일리 워크플로우)

* 원칙은 **"작업 시작 전 `start.sh`, 작업 종료 후 `stop.sh`"**입니다. 작업은 항상 `develop` 브랜치에서 하고,
  기본 브랜치(`main`)에는 `start.sh`가 전날의 `develop`을 병합할 때만 반영됩니다.

① 작업 시작 (어느 PC든)

  `start.sh` — `origin/develop`을 `main`에 병합·푸시한 뒤, 처리한 `develop`을 지우고 `main`에서 새 `develop`을 만듭니다.
  커밋하지 않은 변경이나 푸시하지 않은 로컬 `develop` 커밋이 있으면 아무것도 바꾸지 않고 멈춥니다.

② 작업 종료

  `stop.sh` — `develop`에 WIP 커밋(`chore: save work in progress from <host> (<date>)`)을 만들고 `origin/develop`에 푸시합니다.
  강제 푸시를 하지 않으므로, 다른 PC가 먼저 푸시했으면 거부됩니다 → `git pull --rebase origin develop` 후 다시 실행합니다.

### "아차! 푸시를 안 했네?" 상황 대처법

* PC A에서 `stop.sh`를 실행하지 않고 PC B에서 `start.sh`를 실행해도 PC A의 작업은 사라지지 않습니다.
  나중에 PC A에서 `start.sh`를 실행하면 "푸시하지 않은 로컬 `develop`"을 감지하고 멈춥니다.
  그때 `git checkout develop && stop.sh` → 필요하면 `git pull --rebase origin develop` → `start.sh` 순서로 진행합니다.

## Tools

| 스크립트 | 대상 브랜치 | 하는 일 |
| --- | --- | --- |
| `./scripts/utility/git/branch/develop/start.sh` | `develop` → `main` | 전날 `develop`을 `main`에 병합·푸시하고 새 `develop`을 만듭니다 |
| `./scripts/utility/git/branch/develop/stop.sh` | `develop` | WIP 커밋 + fast-forward 푸시 |
| `./scripts/utility/git/branch/develop/reset.sh` | `develop` | 로컬 산출물을 정리하고, `main`에 병합이 끝난 `develop`(로컬·원격)을 삭제합니다 — **`main` 히스토리는 바꾸지 않습니다**. 파일 헤더 라벨은 아직 `Develop - Clear`입니다 |
| `./scripts/utility/git/branch/main/clear.sh` | `main` | 로컬 산출물을 정리하고 `main` 히스토리를 커밋 하나(`chore: initial reset`)로 다시 만들어 `--force-with-lease`로 푸시한 뒤 `develop`(로컬·원격)을 삭제합니다 |
| `./scripts/utility/git/branch/main/merge.sh` | `origin/develop` → `main` | `origin/develop`을 `main`에 **`--no-ff` 병합 커밋**(`chore: merge develop into main`)으로 합치고 `main`을 일반 푸시합니다. `develop`은 지우지 않습니다 |
| `./scripts/utility/git/branch/main/rebase.sh` | `origin/develop` → `main` | `develop`을 `origin/main` 위로 rebase하고 `main`을 fast-forward한 뒤 **두 브랜치를 한 번의 `--atomic` 푸시**로 올립니다(`develop`은 `--force-with-lease`). `main` 히스토리가 선형으로 남습니다 |

`start.sh`와 `main/{merge,rebase}.sh`의 차이 — `start.sh`는 **하루 루틴**(병합 후 `develop`을 지우고 새로 만듦)이고,
`main/` 두 스크립트는 **`develop`을 유지한 채 `main`에만 통합**합니다. 둘 다 시작 전에 아래를 확인하고 멈춥니다:
커밋하지 않은 변경 · 진행 중인 git 작업 · `origin/develop` 없음 · 로컬 `main`/`develop`에만 있는 커밋 ·
`main`과 공통 히스토리 없음(`main/clear.sh` 이후). 통합할 커밋이 없으면 아무것도 바꾸지 않고 끝납니다.

> ⚠️ 주의: `rebase.sh`는 `develop`의 커밋을 다시 만듭니다(이미 `main` 위에 있으면 바뀌지 않음). 실행한 뒤 **다른 PC**에서는
> `git fetch origin && git switch develop && git reset --hard origin/develop`으로 로컬 `develop`을 맞춰야 합니다 —
> 그러지 않으면 그 PC의 `stop.sh` 푸시가 거부되고 `start.sh`가 "푸시하지 않은 커밋"으로 멈춥니다.
> 충돌 시 두 스크립트 모두 merge/rebase를 abort해 브랜치를 원상태로 두고, 수동 해결 명령을 출력합니다.

> ⚠️ 주의: `main/clear.sh`는 원격 히스토리를 덮어씁니다. 실행 순서는
> **preflight → 확인 메뉴 → `_project.sh` 정리 → orphan 커밋(`git add -A`) → lease 푸시 → `develop` 삭제**이고,
> 아래 경우에는 정리·히스토리 변경 **전에** 멈춥니다:
>
> - `main`이 아닌 브랜치에서 커밋하지 않은 변경이 있음 → `develop/stop.sh`로 저장
> - merge·rebase·cherry-pick 등이 진행 중(이미 `main`에 있어도 검사)
> - `temp_branch`가 이미 있음 · `origin/main`에 로컬에 없는 커밋이 있음
> - `develop`이 `main`과 히스토리를 공유하면서 병합되지 않은 커밋을 가짐 → `develop/start.sh`로 병합
>
> 이전 리셋이 남긴 **관련 없는** `develop`은 메뉴에서 `backup/develop-<short-sha>` 로컬 브랜치로 백업한 뒤 삭제합니다.
> 머신 정리(`/etc/sudoers.d/${USER}` 삭제·Trash 비우기)는 `setPlatform`에서 preflight보다 **먼저** 수행되며,
> `main/clear.sh`·`develop/reset.sh` 둘 다 같습니다.

## Reference

* Git            - [Documents](https://git-scm.com/)
