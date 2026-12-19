# Claude Code 설정 — symfony-scripts 저장소 메모 (`.claude/**`)

이 문서는 이 저장소 `.claude/`의 **현재 구성과 그 구성에서 RSI(재귀적 자기 개선)를 어디까지 적용할지**를 적은 참조
문서다. 판정 기준은 두지 않는다. 다른 프로젝트(products-*)와 달리 이 저장소에는 자체 규칙·스킬이 없고, **사용자 스코프에도
이 저장소 `.claude/**`를 판정할 규칙·스킬이 없다**(§2). 2026-12-17 판은 판정 기준이 사용자 스코프에서 온다고 적었으나,
그 근거가 `~/.claude`가 아닌 구 클론이었다 — 2026-12-19 재대조로 고쳤다.

> 대상 경로 표기 — 요청서의 `~/GitHub/symfony-script/`는 실제로는 `~/GitHub/symfony-scripts/`(복수형)다.
> `[검증됨]` 2026-12-17 [디렉토리 목록]

---

## 1. 현재 구성

| 경로 | 상태 | 비고 |
| --- | --- | --- |
| `.claude/settings.json` | 있음 | `defaultMode: "plan"` · `outputStyle: "abstract-english-style"` · 파괴적 git 명령(`git commit`·`git worktree remove`·`git branch -D`·`git switch` 등)은 `ask` |
| `.claude/settings.local.json` | 있음 | 개인 설정 — gitignore 대상 |
| `.claude/scripts/statusline.sh` | 있음 | `statusLine.command`가 가리키는 스크립트 |
| `.claude/tmp/` | 있음 | 중간 산출물 — gitignore 대상 `[검증됨]` 2026-12-19 [Bash: `git check-ignore -v .claude/tmp/x` → `.gitignore:4`] |
| `.claude/docs/` | **이 문서뿐** | |
| `agents/`·`skills/`·`rules/`·`commands/`·`hooks/`·`output-styles/`·`agent-memory/` | **없음** | |

`[검증됨]` 2026-12-19 [Bash: `git ls-files .claude` → 3파일 · `ls -a .claude` · Read: .claude/settings.json]

**2026-12-17 판의 격차 두 건 — 확인 결과**

- `outputStyle`의 `abstract-english-style`은 사용자 스코프 `~/.claude/output-styles/abstract-english-style.md`에서 해석된다
  `[검증됨]` 2026-12-19 [Bash: `git -C ~/.claude ls-files output-styles`]. 2026-12-17 판의 `[불확실]`은 구 클론만 봤기 때문이다.
- `statusline.sh`는 `~/.claude/scripts/statusline.sh`의 사본이다 — 2행 헤더를 뺀 차이 0행 `[검증됨]` 2026-12-19
  [Bash: `diff <(sed 2d .claude/scripts/statusline.sh) <(sed 2d ~/.claude/scripts/statusline.sh)`]. 교정 SoT는 사용자판이고
  갱신 방향은 사용자판 → 이 사본이다.

## 2. 판정 기준이 오는 곳 — 현재 없음

2026-12-17 판은 `~/.claude/rules/utility-claude-code-rule.md`와 `~/.claude/skills/utility-claude-code-skill/`이 이 저장소의 판정
기준이라고 적었다. 그 근거는 `~/.claude`가 `~/GitHub/tools-anthropic-claude`라는 추정이었는데, 실측은 다르다
`[검증됨]` 2026-12-19 [Bash: `readlink -f ~/.claude` · `git -C ~/.claude ls-files skills rules docs`]:

| 항목 | 실재 |
| --- | --- |
| `~/.claude` | 실디렉토리(심볼릭 링크 아님) — `~/GitHub/tools-anthropic-claude`는 같은 원격의 **별도 구 클론**이다 |
| `~/.claude/rules/utility-claude-code-rule.md` · `~/.claude/skills/utility-claude-code-skill/` | **없음** — 2026-12-09 사용자 스코프 정리로 삭제 |
| `~/.claude/{skills,rules,docs}/symfony-scripts-*` | 0바이트 보류 스캐폴드 — 사용자 결정으로 보류 중이라 진입점·SoT로 인용하지 않는다 |

따라서 이 저장소 `.claude/**`에는 **자동 로드되는 판정 기준이 없다.** 변경할 때 쓸 수 있는 실재 점검은 셋이다.

- 내장 `/code-review` — 변경 diff 리뷰
- `~/.claude/hooks/post-tool-use/utility-claude-code-frontmatter.sh --all` — `.claude/**/*.md` 프론트매터 무결성 수동 검사
  (2026-12-19 이 저장소에서 exit 0 `[검증됨]` [Bash])
- 공식 문서 대조 — <https://code.claude.com/docs/en/settings> 등

`.claude/` 직속에 새 아티팩트 디렉토리(`hooks/`·`skills/` 등)를 만드는 결정은 판정할 규칙이 없으므로 **사용자 결정**이다.

## 3. 재귀적 자기 개선(RSI) — 이 저장소에서의 적용 범위

**결론: 무인 주기 실행(cron + `claude -p`)은 두지 않는다.** RSI가 다듬을 `.claude/**` 표면이 `settings.json`과 루트 `CLAUDE.md`뿐이고,
`settings.json`은 RSI가 고쳐서는 안 되는 보호 대상이라(권한을 스스로 넓히는 경로) 자동 실행의 이득이 비용보다 작다.
2026-12-19에 이유가 하나 늘었다 — 판정 기준(§2)이 없어 자동 교정의 합격선을 정할 수 없다.

| 다른 프로젝트의 RSI 구성 요소 | 이 저장소 |
| --- | --- |
| 신호 훅(`hooks/session-end/`·`hooks/post-tool-use-failure/`의 `utility-claude-code-rsi-signal.sh`) | **선택 · 미도입** — 쓰려면 `hooks/`를 새로 만들고(§2 — 사용자 결정) 프로젝트 `settings.json`에 배선한다. 로그 위치 `.claude/tmp/`는 gitignore 대상이다(§1) |
| 교정 메모(`CLAUDE.md` 한 줄 → `.claude/tmp/utility/claude-code/rsi/inbox.md`) | **권장 · 미도입** — 루트 `CLAUDE.md`에 아직 그 줄이 없다 `[검증됨]` 2026-12-19 [Bash: `grep -c inbox CLAUDE.md` → 0]. 비용이 거의 없고, 반복 교정이 쌓이면 `CLAUDE.md` 개선 근거가 된다 |
| 검토·개선 | **월 1회 수동** — inbox를 읽고 루트 `CLAUDE.md`를 직접 다듬은 뒤 §2의 점검 셋으로 확인한다. 2026-12-17 판의 진입점 `/utility-claude-code-skill`(사용자 스코프 판)은 2026-12-09에 삭제돼 없다 |
| 검증 게이트·실행기(`rsi-validate.sh`·`rsi-run.sh`) | **두지 않는다** — 무인 실행을 두지 않으므로 필요가 없다. 도입하려면 둘 곳(`skills/` 등 아티팩트 루트)을 새로 만들어야 해 사용자 결정이다. 2026-12-17 판의 "만들면 사용자 스코프 스킬을 가리게 된다"는 방향이 반대였다 — 동명이면 개인 스킬이 프로젝트 스킬을 이기고, 그 사용자 스코프 스킬도 이제 없다 |
| `/loop` 보조 루프 | bare `/loop`의 기본 프롬프트는 프로젝트 `.claude/loop.md`가 우선이고, 없으면 `~/.claude/loop.md`가 적용된다 `[검증됨]` 2026-12-19 [WebFetch: https://code.claude.com/docs/en/scheduled-tasks]. 지금은 둘 다 없다 `[검증됨]` [Bash: `ls`]. 둔다면 이 저장소용 프롬프트는 "RSI 무인 실행 미도입" 한 줄로 끝나야 한다 |

이 저장소의 대화형 세션은 `defaultMode: "plan"`이고 파괴적 git 명령이 `ask`라, 수동 검토 중에도 커밋·브랜치 조작은 매번
확인을 거친다. 셸 실행기를 두더라도 그 `git` 호출은 Claude가 아니라 셸이 하므로 이 `ask` 규칙에 걸리지 않는다는 점은
알고 둔다 — 그래서 실행기에는 보호 경로·대상 범위 검증이 반드시 함께 있어야 한다(아래 정본 템플릿의 `rsi-validate.sh`).

## 4. 참고

- 프로젝트별 RSI 정본 템플릿: `~/GitHub/products-ai/.claude/docs/utility-claude-code-docs.md` §7 — 2026-12-19 결함 교정판(§7.9)
- 사용자 스코프 하네스에 실재하는 것: `git -C ~/.claude ls-files` (요약은 `~/.claude/README.md`의 `## 프로젝트 구조`).
  `~/GitHub/tools-anthropic-claude/`는 `~/.claude`의 구 클론이라 판정 근거로 인용하지 않는다
- 스케줄 작업·`loop.md`: <https://code.claude.com/docs/en/scheduled-tasks>
- 스킬 우선순위(개인 > 프로젝트): <https://code.claude.com/docs/en/skills>
