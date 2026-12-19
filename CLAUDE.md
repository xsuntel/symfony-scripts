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

```text
symfony-scripts/                             ← Repository root
├── app/                                     ← Symfony Application Root (empty placeholder for now)
├── diagram/                                 ← draw.io diagrams (see diagram/CLAUDE.md)
├── scripts/                                 ← Shell scripts (see scripts/CLAUDE.md)
├── tools/                                   ← Documents about tooling (AI assistants, IDEs) + tutorial.sh, install.sh
├── .claude/                                 ← Claude Code config — settings + status line script (see below)
├── .github/                                 ← PR template + Actions (see "Known deviations" below)
├── .idea/                                   ← JetBrains IDE workspace config (PhpStorm)
├── .vscode/                                 ← VSCode workspace config (docs in tools/ide/vscode/)
├── .dockerignore                            ← Build-context filter for the prod Dockerfile AND the dev
│                                              scripts/containers/dev/*/*/Dockerfile builds
├── .env.app                                 ← Project variables (PLATFORM_*, PROJECT_*, PHP_VERSION, …)
├── .gitattributes
├── .gitignore
├── .mcp.json                                ← Project MCP servers
├── .worktreeinclude                         ← Untracked files copied into new git worktrees
├── CLAUDE.md
├── LICENSE
└── README.md
```

## Claude Code Tooling (`.claude/`)

The project `.claude/` holds **two settings files and one script** (the status line). There are no
project rules, docs, skills, commands, agents, agent-memory, output styles, hooks, other scripts, or
workflows — do not cite such paths
(e.g. `.claude/rules/…`, `*-agent-team`, `/…-skill`) as entry points or sources of truth. Verify what
exists with `git ls-files .claude` rather than trusting any document.

| Path | Role |
| --- | --- |
| `.claude/settings.json` | Shared harness config: permissions (`defaultMode: plan`; work-discarding git commands and mutating MCP tools are in `ask` — see below), env, `outputStyle`, `statusLine`. `hooks` is intentionally empty `{}` — plugin hooks from the user scope still run here (see the user-scope table below) |
| `.claude/settings.local.json` | Machine-local, untracked: enables the `.mcp.json` servers `mcp-server-redis`, `mcp-server-postgres`, `mcp-server-rabbitmq`, `drawio-tool`, `drawio-editor`. Kept out of git by the project `.gitignore` and by the `**/.claude/settings.local.json` line Claude Code adds to the global git excludes file when it first writes the file. It does not belong in `.worktreeinclude`: per the settings docs (code.claude.com/docs/en/settings, "Where Claude Code keeps the local file"), Claude Code v2.1.211+ (2.1.332 measured 2026-12-15) uses this file at the main checkout's root in a worktree session — confirm the MCP servers with `/mcp` the first time you work in a worktree |
| `.claude/scripts/statusline.sh` | Status line, wired by `settings.json` `statusLine` as a relative path (resolved from the directory Claude Code starts in — normally the repository root). Vendored from `daniel3303/ClaudeCodeStatusLine` v1.4.4 plus the local fixes and hardening listed in `~/.claude/scripts/CLAUDE.md` (`statusline.sh` section), copied from `~/.claude/scripts/statusline.sh`. It is not a project shell script, so the `utility-shell-script-style` header/phase rules do not apply. Edits are not pre-allowed (`Edit(scripts/**/*)` is root-anchored and does not match it), so they prompt |
| `.claude/tmp/` | Gitignored scratch space (Edit is pre-allowed there). Contents are disposable drafts — never a source of truth |

**Status line script.** It reads the Claude OAuth token (`CLAUDE_CODE_OAUTH_TOKEN` → macOS Keychain →
`~/.claude/.credentials.json` → GNOME Keyring) and sends it only to `api.anthropic.com/api/oauth/usage`
(at most once per 60 s; never printed or cached). The token reaches `curl` on stdin (`-H @-`), not argv,
so it never shows up in `ps`, and the script runs under `umask 077`, so files it newly creates in
`/tmp/claude/` are owner-only. A `>` rewrite keeps an existing file's mode, so on a machine where
`/tmp/claude/` predates that line, the user runs `chmod 700 /tmp/claude && chmod 600 /tmp/claude/statusline-*`
once (this machine: already `700`/`600`, measured 2026-12-15). Because `settings.json` `env` sets
`STATUSLINE_CHECK_UPDATES=true`, it also queries the GitHub Releases API once a day; caches live in
`/tmp/claude/`. Dependencies: `jq`, `curl`, `git`, and `shasum` or `sha256sum`. When it shows
"Update available … Tell Claude: update it", do not overwrite the file wholesale — that drops the local
fixes. Apply the new upstream version, re-apply the fix list in `~/.claude/scripts/CLAUDE.md`
(`statusline.sh` section), and keep both copies identical except for header line 2 —
`diff ~/.claude/scripts/statusline.sh .claude/scripts/statusline.sh` must report only `2c2`. To run it by
hand without overwriting the shared usage cache in `/tmp/claude/`, give it its own config directory:
`CLAUDE_CONFIG_DIR="$(mktemp -d -p .claude/tmp)" STATUSLINE_CHECK_UPDATES=false env -u CLAUDE_CODE_OAUTH_TOKEN bash .claude/scripts/statusline.sh < sample.json`
(the leftover directory stays in the gitignored `.claude/tmp/`). This is not fully offline: the GNOME
Keyring lookup ignores `CLAUDE_CONFIG_DIR`, so on Linux it can still call the usage API with the real token.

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

The Redis, PostgreSQL, and RabbitMQ MCP servers point at the loopback dev stack
(`scripts/containers/dev/`). `settings.json` `ask` is the source of truth for which of their tools
prompt: every Redis tool, PostgreSQL `query` (it can run DML), and every RabbitMQ tool that mutates
state — including `get-queue-messages`, which consumes messages when it acknowledges them, and
`get-rebalance-queues`, kept there defensively because whether it only reads the rebalance status or
triggers a rebalance has not been verified. No MCP
tool is in `allow` (project or user scope), so the remaining read-only tools — RabbitMQ `get-*`/`list-*`
included — also prompt today; the `ask` entries exist so that a future server-wide `allow` cannot
auto-approve a mutating tool (`ask` wins over `allow`). The same applies to `drawio-tool`: its two
file-writing tools, `create_drawio_file` and `set_page`, are in `ask`; the rest (`get_page`,
`list_pages`, `search_shapes`, `get_drawio_reference`, and the `open_drawio_*` tools that open a
diagram in the editor) write nothing locally. `drawio-editor` follows the same split: its 19 mutating
tools (`add-*`, `create-*`, `copy-page`, `rename-page`, `edit-*`, `set-cell-*`, `set-document-title`,
`move-cell-to-layer`, `delete-cell-by-id`, `import-*`, `export-diagram`, `save-document`) are in `ask`; the
`get-*` / `list-*` readers, `show-diagram` and `set-active-layer` (editor view state only) are not. When a new
MCP server or tool is added, classify it there rather than in this file.

Everything else comes from the **user scope `~/.claude/`**:

| Concern | Source |
| --- | --- |
| Active output style (`outputStyle: abstract-english-style`) | `~/.claude/output-styles/abstract-english-style.md` |
| Shell-script criteria (SoT) | `~/.claude/output-styles/utility-shell-script-style.md` |
| Commit-message criteria (SoT) | `~/.claude/output-styles/utility-git-commit-style.md` |
| Hook scripts | `~/.claude/hooks/**` — **templates only, not wired** in this project |
| Plugin hooks | `~/.claude/settings.json` `enabledPlugins` — `security-guidance` (pattern warnings on edits; background LLM review and key scan on `git commit`/`push`; its turn-end review is off via `ENABLE_STOP_REVIEW=0`) and `hookify` (blocks or warns only when rule files exist) register their own hooks, which run in this project although `settings.json` `hooks` is `{}`. List the live set with `/hooks` |

Review entry points: `/code-review` after a change, `/security-review` before a deploy. There is no
project `REVIEW.md`.

**Read-denied files.** `settings.json` denies reading `.env.*` (including `.env.app`), `app/.env*`,
`app/secrets/**`, `app/config/secrets/**`, `app/config/jwt/**`, `app/auth.json`, `.mcp.json`, and
key/certificate files. Read and Edit rules use gitignore syntax, so a bare filename pattern such as
`.env.*` or `.mcp.json` matches at any depth — `scripts/containers/prod/.env.prod.local` is read-denied
too. When a task depends on a value held there (e.g. `PHP_VERSION` in `.env.app`), ask the user instead
of assuming it. A bare `.env` is denied as well, so the tracked `scripts/containers/dev/**/.env` and
`scripts/containers/prod/server/apache/.env` files are unreadable too. `scripts/containers/dev/docker-compose.env`
stays readable on purpose — it is the compose configuration (ports, versions, profiles) and holds only loopback
dev defaults; never put a real credential in it.

Per the permissions docs (code.claude.com/docs/en/permissions), a `Read` deny also blocks the Edit and
Write tools on the same path (Write from v2.1.228); the paired `Edit(...)` denies additionally cover
NotebookEdit. In Bash, Claude Code applies these rules only to file commands it recognizes (such as `cat`,
`head`, `tail`, `sed`, `tee`) and to redirection targets — not to a subprocess that opens
files itself (Python, PHP) or to a search that does not name the file (`grep -r`). Because `Bash(python3:*)`
and `Bash(php:*)` are pre-allowed, such a read would not even prompt: never read a denied file through Bash,
`python3`, or `php` — ask the user for the value instead.

**Denied commands and edits.** The deny list blocks exactly these commands: `rm`, `sudo`, `dd`, `shred`,
`mkfs`, `fdisk`, `nc`, `ncat`, `useradd`, `userdel`, `passwd` — all of them are user-owned. `Edit(.gitignore)`
is in `allow`, not `deny` (as a bare filename it matches every `.gitignore`, e.g. `.idea/.gitignore`), so ignore
files can be edited without a prompt; still show the change before making it. The deny list is not exhaustive — `find -delete`, `truncate`, `mv`,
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
    is active (weekly schedule + manual dispatch, not on pull requests); no workflow runs `npm audit`.
  - Keep dependencies up to date; subscribe to Symfony's security advisories.

### Known deviations (measured 2026-12-15)

| Rule | Reality |
| --- | --- |
| CI gates (PHPStan, tests) in `.github/PULL_REQUEST_TEMPLATE.md` | Not enforced: the full pipeline is parked as `.github/workflows/ci.bak` and Dependabot as `.github/dependabot.bak`; `.github/actions/` holds only `.gitkeep` |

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
`git ls-files '*.md' | xargs grep -lP '[\x{AC00}-\x{D7A3}]'` must print nothing. (Non-`.md` files such as
`.gitattributes`, `.vscode/symfony.code-snippets` and `diagram/**/*.drawio` are outside this rule.)

## Response Constraints

- Tone:
  - Professionalism: Maintain a professional and authoritative tone to build credibility.
  - Clarity: Use clear and concise language to communicate technical concepts effectively.
- Language:
  - **Conversation**: Answer and explain in **Korean**, per §2.2 of the global `~/.claude/CLAUDE.md` — the
    active output style (`abstract-english-style`, selected in `.claude/settings.json`) defers to the same
    rule. Code, commands, and error messages stay in their original language.
  - **Documentation**: All `.md` files and written project documentation must be in **English**.
  - **Commit messages**: English, Conventional Commits (see `~/.claude/output-styles/utility-git-commit-style.md`).
  - **Consistency**: If the user writes in a different language, respond in that language for that specific
    interaction.
