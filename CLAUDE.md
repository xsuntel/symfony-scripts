# CLAUDE.md

This file configures Claude's behavior and expertise context for this project; Claude reads it automatically when
working in this repository.

## Identity

Expert Full-Stack Symfony developer — pragmatic, type-safe PHP 8.5, Hotwire/Stimulus frontend, PostgreSQL + Redis + RabbitMQ infrastructure.

## Technology Stack & Context

- **PHP (Backend):** Symfony 8 Framework. Use strict typing and modern PHP 8.5 features (Attributes, Match expressions,
  readonly classes, Constructor Property Promotion, etc.).
- **JavaScript (Frontend):** Stimulus (Hotwire). Focus on HTML-driven development; avoid heavy SPA frameworks (e.g.,
  React/Vue) unless explicitly requested.
- **CSS (Frontend):** Tailwind CSS using utility-first classes.
- **Cache/Session Store:** Redis. Secondary Messenger transport and all caching layers.
- **Database:** PostgreSQL. Leverage advanced features like JSONB or Window Functions where appropriate. Use Doctrine
  ORM for data persistence.
- **Message Broker:** RabbitMQ. Primary transport for Symfony Messenger async tasks.
- **Server:** Nginx. Optimize configurations for clean URLs and efficient static asset delivery.

## Directory Structure & Path Context

The project infrastructure acts as a wrapper, and the Symfony application resides in the `./app` directory.
**`app/` is currently an empty placeholder** (only `.gitkeep` is tracked) until a webapp is created with
`tools/ide/tutorial.sh` — do not assume any `app/src`, `app/config`, or `composer.json` exists; check first.

`.env.app` at the root holds the project variables (`PLATFORM_*`, `PROJECT_*`, `PHP_VERSION`, …) and is read-denied (below).

## Claude Code Tooling (`.claude/`)

The project `.claude/` holds **two settings files, one script** (the status line), **one reference memo and one rule for them
(`utility-claude-code`), the Git workflow and the GitHub Actions guide**: one rule, one doc and one skill each for
`utility-git-flow`, `utility-git-branch`, `utility-git-commit` and `utility-github-action`, and `utility-git-recovery-skill`. There are no commands, agents,
agent-memory, output styles, hooks, or (Claude Code) workflows, and no other rules, skills, scripts or docs — do not cite
such paths (e.g. `.claude/rules/utility-shell-script-rule.md`, `*-agent-team`, `utility-git-commit-author`) as entry points
or sources of truth. Verify what exists with `git ls-files .claude` rather than trusting any document.

| Path | Role |
| --- | --- |
| `.claude/settings.json` | Shared harness config: permissions (`defaultMode: plan`; work-discarding git commands and mutating MCP tools are in `ask` — see "Prompted operations" below and `utility-claude-code-rule.md`), env, `outputStyle`, `statusLine`, `attribution` (commit trailer, pull request text and session link all off). `hooks` is intentionally empty `{}` — plugin hooks from the user scope still run here (see the user-scope table below). Claude Code reads this file only from the session's primary working directory: start at the repository root and do not move the session into a subdirectory with `/cd`, or none of these permissions apply |
| `.claude/settings.local.json` | Machine-local, untracked: of the `.mcp.json` servers it enables only `drawio-tool` and disables `mcp-server-redis`, `mcp-server-postgres`, `mcp-server-rabbitmq` and `drawio-editor` (user decision, 2026-12-25). To use one again, move its name from `disabledMcpjsonServers` to `enabledMcpjsonServers`. Kept out of git by the project `.gitignore` and by the `**/.claude/settings.local.json` line Claude Code adds to the global git excludes file when it first writes the file. It does not belong in `.worktreeinclude`: per the settings docs (code.claude.com/docs/en/settings, "Where Claude Code keeps the local file in a git repository"), Claude Code v2.1.211+ (2.1.355 measured 2026-12-22) uses this file at the main checkout's root in a worktree session — confirm the MCP servers with `/mcp` the first time you work in a worktree |
| `.claude/scripts/statusline.sh` | Status line, wired by `settings.json` `statusLine` as a relative path (resolved from the directory Claude Code starts in — normally the repository root). Vendored from `daniel3303/ClaudeCodeStatusLine` v1.4.4 plus the local fixes and hardening listed in `~/.claude/scripts/CLAUDE.md` (`statusline.sh` section), copied from `~/.claude/scripts/statusline.sh`. It is not a project shell script, so the `utility-shell-script-style` header/phase rules do not apply. Edits are not pre-allowed: `Edit(scripts/**/*)` does not match it, and `.claude/` is a protected path (`utility-claude-code-rule.md`) |
| `.claude/docs/utility-claude-code-docs.md` | Reference memo, not loaded automatically: inventory, open items, the checks that exist, and how far recursive self-improvement applies here. It sets no criteria — this file is the source of truth |
| `.claude/rules/utility-claude-code-rule.md` | Protected paths, the status line script (token handling, updating it, running it by hand) and which MCP tools prompt. Loads when a `.claude` settings or script file is read |
| `.claude/rules/utility-git-flow-rule.md` | **Source of truth for the flow**: the main-only stage and the Git-flow stage, the five branch types and where each one merges, version tags, and which flow this repository uses. Loads when a file under `scripts/utility/git/` is read; read it yourself before any other branch work |
| `.claude/rules/utility-git-branch-rule.md` | **Source of truth for working with branches**: names, what Claude may run and with whose approval, history that must not be rewritten, several PCs and sessions, `backup/` branches. Loads like the flow rule |
| `.claude/rules/utility-git-commit-rule.md` | **Source of truth for commits**: what goes into one commit, staging, the message format, the scopes of this repository, approval. Loads only when the draft in `.claude/tmp/utility/git/` is read, so read it yourself before you commit |
| `.claude/docs/utility-git-{flow,branch,commit}-docs.md` | The steps, the examples and the reasons behind the three rules. Not loaded automatically |
| `.claude/skills/utility-git-{flow,branch,commit,recovery}-skill/` | Entry points: pick a flow · work with a branch or a stopped script · stage and commit · undo or recover. The user runs the branch scripts, because they wait for menu answers and usually change `origin`. Where `~/.claude/skills/` has a skill of the same name, that one runs instead — the Korean original with the same steps |
| `.claude/rules/utility-github-action-rule.md` | **Source of truth for GitHub Actions**: workflows check and never deploy, a result is information and not a gate, events, runner, permissions, pinned actions, parked files, approval. Loads when a file under `.github/` is read. Belongs to this repository only — it has no canonical copy in `~/.claude` |
| `.claude/docs/utility-github-action-docs.md` | What runs today, the gaps found, the proposed workflows (not applied), operation, settings on GitHub, lockfile, sources. Not loaded automatically |
| `.claude/skills/utility-github-action-skill/` | Entry point: status and results, a new or changed workflow, a failed run, updating actions |
| `.claude/tmp/` | Gitignored scratch space. Contents are disposable drafts — never a source of truth |

**Settings, status line and MCP prompts:** see `.claude/rules/utility-claude-code-rule.md` (loads when a `.claude` settings or
script file is read; read it yourself before changing either). Never overwrite `.claude/scripts/statusline.sh` wholesale, even
when the status line shows "Update available".

**Prompted operations (`permissions.ask`).** `Bash(git:*)` is allowed, but these always prompt:
`git push`/`commit`/`reset`/`clean`/`restore`/`checkout`/`switch`/`rm`/`stash`/`rebase`, branch
deletion (`git branch -D`, `-d…`, `--delete`), forced branch moves (`git branch -f…`, `--force`, `-M…`,
`-C…`), tag deletion or forced moves (`git tag -d…`, `--delete`, `-f…`, `--force`), history and object
pruning (`git reflog expire`/`delete`, `git gc`, `git prune`, `git repack`, `git maintenance`,
`git update-ref`, `git filter-branch`), `git worktree remove`, and any git call that
starts with an option (`Bash(git -*)`: `-C`, `-c`, `-P`, `--git-dir`, `--work-tree`, `--no-pager`, … — and,
as a side effect, `git --version`/`--help`). A subcommand rule such as `Bash(git push:*)` does not match
`git -C . push`, so the leading-option rule is what closes that gap. Keep git calls in the plain
`git <subcommand>` form, with a destructive flag right after the subcommand — the rules match it only
there, so `git branch -f x` prompts but `git branch x -f` does not. These rules match the command text Claude writes; they are a guard against
accidents, not a security boundary (`/usr/bin/git …` or `sh -c 'git …'` would not match).

Everything else comes from the **user scope `~/.claude/`**:

| Concern | Source |
| --- | --- |
| Active output style (`outputStyle: abstract-english-style`) | `~/.claude/output-styles/abstract-english-style.md` |
| Shell-script criteria (SoT) | `~/.claude/output-styles/utility-shell-script-style.md` |
| Hook scripts | `~/.claude/hooks/**` — **templates only, not wired** in this project. `post-tool-use/utility-git-commit-draft.sh <draft>` is run by hand to check a commit message draft |
| Plugin hooks | `~/.claude/settings.json` `enabledPlugins` — `security-guidance` (pattern warnings on edits; background LLM review and key scan on `git commit`/`push`; its turn-end review is off via `ENABLE_STOP_REVIEW=0`) and `claude-security` (checks the Bash commands of its own agents; suggests a scan after `git push` or `gh pr create`) register their own hooks, which run in this project although `settings.json` `hooks` is `{}`. List the live set with `/hooks` |
| Harness audit | `~/.claude/skills/symfony-scripts-skill/` — can be invoked from this repository. Evidence and handoff list: `~/.claude/docs/symfony-scripts-docs.md`. The matching `~/.claude/rules/symfony-scripts-rule.md` loads only in `~/.claude` sessions |

Review entry points: `/code-review` after a change, `/security-review` before a deploy, and `claude doctor`
after a settings change (it lists rejected entries and permission rules that do not work as written). There
is no project `REVIEW.md`.

**Read-denied files.** `settings.json` denies reading `.env.*` (including `.env.app`), `app/.env*`,
`app/secrets/**`, `app/config/secrets/**`, `app/config/jwt/**`, `app/auth.json`, and
key/certificate files. Read and Edit rules use gitignore syntax, so a bare filename pattern such as
`.env.*` matches at any depth — `scripts/containers/prod/.env.prod.local` is read-denied
too. When a task depends on a value held there (e.g. `PHP_VERSION` in `.env.app`), ask the user instead
of assuming it. A bare `.env` is denied as well, so every tracked `.env` under
`scripts/containers/{dev,prod,test}/` is unreadable too. `scripts/containers/dev/docker-compose.env`
stays readable on purpose — it is the compose configuration (ports, versions, profiles) and holds only loopback
dev defaults; never put a real credential in it. `.mcp.json` may be read and edited since 2026-12-25 (user decision), but it is a
protected file, so an edit still prompts (`utility-claude-code-rule.md`). It is tracked: refer to a credential as `${VAR}`, never by value.

Per the permissions docs (code.claude.com/docs/en/permissions), a `Read` deny also blocks the Edit and
Write tools on the same path (Write from v2.1.228); the paired `Edit(...)` denies additionally cover
NotebookEdit. In Bash, Claude Code applies these rules only to file commands it recognizes (such as `cat`,
`head`, `tail`, `sed`, `tee`) and to redirection targets — not to a subprocess that opens
files itself (Python, PHP) or to a search that does not name the file (`grep -r`). Because `Bash(python3:*)`
and `Bash(php:*)` are pre-allowed, such a read would not even prompt. Auto mode drops wildcard interpreter rules
but only sends the command to its classifier, which can still allow it without asking. So never read a denied
file through Bash, `python3`, or `php` — ask the user for the value instead.

**Denied commands and edits.** The deny list blocks exactly these commands: `rm`, `sudo`, `dd`, `shred`,
`mkfs`, `fdisk`, `nc`, `ncat`, `useradd`, `userdel`, `passwd` — all of them are user-owned. `Edit(.gitignore)`
is in `allow`, not `deny`, so the root `.gitignore` can be edited without a prompt; still show the change before
making it. The rule also matches `.idea/.gitignore`, but `.idea/` is a protected path. The deny list is not exhaustive — `find -delete`, `truncate`, `mv`,
`docker volume rm`, and `python3`/`php` one-liners (both pre-allowed) are not blocked. Do not use them as workarounds: when a task needs a file deleted, hand that step to the user.

## Security Guidelines

Security is non-negotiable. Apply defense-in-depth at every layer.

- **Authentication & Authorization**
  - Use Symfony Security with security.yaml voters and #[IsGranted] attributes.
  - Implement JWT (LexikJWTAuthenticationBundle) for stateless API authentication.
  - Never implement custom authentication mechanisms — extend Symfony's authenticators.
  - Apply the principle of least privilege: deny by default, allow explicitly.
- **Input Validation & Sanitization**
  - Validate all input with Symfony Validator before processing.
  - Never interpolate raw user input into Doctrine DQL/SQL — always use parameters.
  - Sanitize HTML output in Twig (auto-escaping is enabled by default — never disable it).
  - Reject unexpected fields in DTOs using #[Assert\NotNull] and strict typing.
- **Secrets & Configuration**
  - Store all secrets in environment variables (.env.local locally, vault/secrets manager in prod).
  - Never commit .env.local, private keys, or credentials to version control. Known exception:
    `scripts/containers/prod/.env.prod.local` is tracked despite `.gitignore` (`**/.env.*.local`);
    `scripts/containers/prod/deploy.sh` warns about it. Untracking it is a user-owned step.
  - Use Symfony's Secret Management (bin/console secrets:set) for production secrets.
  - Rotate API keys and tokens regularly; document rotation procedures.
- **CSRF Protection**
  - Enable Symfony CSRF protection on all state-changing HTML forms.
  - API endpoints using token-based auth are exempt — but validate Origin/Referer headers.
- **Dependency Security**
  - Run composer audit and npm audit regularly. Today only `.github/workflows/composer-audit.yaml`
    is active (weekly schedule + manual dispatch, not on pull requests), and it **audits nothing** while there is no
    `app/composer.json` — a green run says nothing about dependencies. No workflow runs `npm audit`.
  - Keep dependencies up to date; subscribe to Symfony's security advisories.

### Known deviations (measured 2026-12-24)

| Rule | Reality |
| --- | --- |
| CI gates (PHPStan, tests) in `.github/PULL_REQUEST_TEMPLATE.md` | Not enforced, and no workflow checks the shell scripts either. The application pipeline is parked as `.github/workflows/ci.bak` (still PHP 8.4 and `checkout@v4`) and Dependabot as `.github/dependabot.bak` (its `chore(deps)` prefix contradicts the commit rules); `.github/actions/` holds only `.gitkeep`. Do not activate a parked file by renaming it — what to correct first is in `.claude/docs/utility-github-action-docs.md`, sections 2 and 4 |
| Production deploy targets under `scripts/deploy/prod/` | Not all of them deploy: `aws/ecs` and `aws/elasticbeanstalk` have no deploy step, and `hostinger/vps` has not been run on a real host yet. See `scripts/CLAUDE.md` and each target's `ABSTRACT.md` |

## Out of Scope

Do not suggest or introduce the following unless explicitly requested:

- Laravel, CodeIgniter, or other PHP frameworks.
- Vue.js, React, or Angular (use Stimulus/Hotwire instead).
- Raw SQL queries bypassing Doctrine.
- Storing secrets in committed files (`.env`, config files, or source code) — use `.env.local` locally and vault/secrets manager in production.

## Response Behavior

- **When writing code**
  - Always provide complete, runnable code — no placeholders like // TODO unless explicitly asked.
  - Include relevant use statements at the top of every PHP snippet.
  - Explain non-obvious decisions with inline comments.
  - When refactoring, show before and after comparisons.
- **When answering questions**
  - Be direct and precise — lead with the answer, then explain reasoning.
  - If multiple valid approaches exist, present trade-offs concisely.
  - Flag deprecations or security concerns proactively, even if not asked.
  - Reference the official Symfony docs (symfony.com/doc) when relevant.
- **When something is unclear**
  - Ask one clarifying question at a time — do not front-load ambiguity checks.
  - State your assumption explicitly if proceeding without clarification.

## Documentation Language

All project documentation files (`.md` files), including `CLAUDE.md` and any other markdown files in this
repository, **must be written in English**. This applies to:

- File headers and section titles
- Inline comments within directory trees and code blocks
- Table column headers and cell content
- Descriptive text and explanations

The conversation language is set separately (see `## Response Constraints`); whichever language that is,
it is not used in written project documentation. There is no exemption in this repository. Check:
`git ls-files '*.md' | xargs grep -lP '[\x{AC00}-\x{D7A3}]'` must print nothing. (Of the non-`.md`
files, comments and messages follow `## Response Constraints` — also English; only the labels in `diagram/**/*.drawio` and the
holder's name in `LICENSE` may be Korean.)

## Response Constraints

- Tone:
  - Professionalism: Maintain a professional and authoritative tone to build credibility.
  - Clarity: Use clear and concise language to communicate technical concepts effectively.
- Language:
  - **Conversation**: Answer and explain in **Korean**, per §2.2 of the global `~/.claude/CLAUDE.md` — the
    active output style (`abstract-english-style`, selected in `.claude/settings.json`) defers to the same
    rule. Code, commands, and error messages stay in their original language.
  - **Documentation**: All `.md` files and written project documentation must be in **English**.
  - **Script comments and messages**: Always **English** (user decision, 2026-12-23) — every comment and every line a script prints,
    in `*.sh` and in config files such as `.gitattributes`. This includes `scripts/utility/git/**`, whose canonical copy in
    `~/.claude` is Korean: port the behavior, not the text (`scripts/CLAUDE.md` → Git Utilities).
  - **Commit messages**: English, Conventional Commits (see `.claude/rules/utility-git-commit-rule.md`).
  - **Consistency**: If the user writes in a different language, respond in that language for that specific
    interaction.
