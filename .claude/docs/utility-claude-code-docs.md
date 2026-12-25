# Claude Code Configuration — `.claude/` Reference Memo

What this repository's `.claude/` contains, which checks exist for changing it, and how far recursive
self-improvement (RSI) applies here. This memo is not loaded automatically and sets no criteria: the source of truth is
the root `CLAUDE.md`, section "Claude Code Tooling", and `.claude/rules/utility-claude-code-rule.md`. If they disagree with this memo,
follow them and fix this file.

Measured on 2026-12-22 with Claude Code 2.1.355; the inventory in section 1 was re-measured on 2026-12-25. Re-measure
before relying on a value.

---

## 1. Current contents

| Path | Git | Notes |
| --- | --- | --- |
| `.claude/settings.json` | tracked | Shared configuration: permissions, `env`, `outputStyle`, `statusLine`, `attribution`; `hooks` is `{}` |
| `.claude/settings.local.json` | ignored | Chooses the `.mcp.json` servers for this machine: only `drawio-tool` is enabled since 2026-12-25 |
| `.claude/scripts/statusline.sh` | tracked | Copy of `~/.claude/scripts/statusline.sh`; only header line 2 differs. Changes go to the user-scope file first, then here |
| `.claude/docs/utility-claude-code-docs.md` | tracked | This memo |
| `.claude/rules/utility-claude-code-rule.md` | tracked | Protected paths, status line script and MCP prompts, moved out of the root `CLAUDE.md` on 2026-12-25 at the user's request. `paths`: the two settings files and `.claude/scripts/**` |
| `.claude/rules/utility-git-{flow,branch,commit}-rule.md` | tracked | Sources of truth for the flow, for working with branches and for commits, added on 2026-12-24 at the user's request. `paths`: `scripts/utility/git/**` for the first two, the commit draft and its review file for the third |
| `.claude/docs/utility-git-{flow,branch,commit}-docs.md` | tracked | Steps, examples and reasons behind those rules |
| `.claude/skills/utility-git-{flow,branch,commit,recovery}-skill/SKILL.md` | tracked | Entry points: pick a flow, work with a branch or a stopped script, stage and commit, undo or recover |
| `.claude/rules/utility-github-action-rule.md` | tracked | Source of truth for GitHub Actions, added on 2026-12-24 at the user's request. `paths`: `.github/**`. No canonical copy in `~/.claude` |
| `.claude/docs/utility-github-action-docs.md` | tracked | Current state, gaps, proposed workflows (not applied), operation, settings, lockfile, sources |
| `.claude/skills/utility-github-action-skill/SKILL.md` | tracked | Entry point: status, new or changed workflow, failed run, action update |
| `.claude/tmp/` | ignored | Scratch space |

There is no `agents/`, `commands/`, `hooks/`, `output-styles/`, or `agent-memory/`, and `rules/` and `skills/` hold only the
Claude Code settings rule, the Git workflow and the GitHub Actions guide. Creating one of the missing directories, or another rule or skill, is a user decision.

`[Verified]` 2026-12-25 [Bash: `git ls-files -c -o --exclude-standard .claude` → 17 files · `git check-ignore -v .claude/tmp/x .claude/settings.local.json` ·
`diff ~/.claude/scripts/statusline.sh .claude/scripts/statusline.sh` → `2c2`]

### Open items

| Item | Detail |
| --- | --- |
| Two `allow` rules match nothing | `Bash(app/vendor/bin/*:*)` and `Bash(vendor/bin/*:*)` mix `*` with the trailing `:*`, so Claude Code reads the first `*` literally. Harmless while `app/` is empty: the commands prompt. A working form such as `Bash(app/vendor/bin/*)` would start approving them without a prompt, so the change is a user decision. `[Verified]` [Bash: `claude doctor`] |
| `Edit(.claude/tmp/**/*)` in `allow` has no effect | `.claude/` is a protected path, and no `allow` rule pre-approves a write there. `[Verified]` [<https://code.claude.com/docs/en/permission-modes>, "Protected paths"] |
| The status line is one upstream release behind | v1.4.5 (2026-11-01) only moves the effort level into parentheses after the model name. `[Verified]` [GitHub compare `v1.4.4...v1.4.5`] |

## 2. Where the criteria come from

| Source | In a session opened here | Role |
| --- | --- | --- |
| Root `CLAUDE.md`, plus `CLAUDE.md` files in subdirectories | Root: always loaded. Others: loaded when files there are read | Source of truth for this repository, including `.claude/` |
| `.claude/rules/utility-claude-code-rule.md` | Loaded when a `.claude` settings file or a file under `.claude/scripts/` is read | Protected paths, status line script, which MCP tools prompt |
| `.claude/rules/utility-git-flow-rule.md`, `utility-git-branch-rule.md` | Loaded when a file under `scripts/utility/git/` is read | Stages, flows, merge directions and versions · names, approval, history, several PCs and sessions |
| `.claude/rules/utility-git-commit-rule.md` | Loaded when the commit draft in `.claude/tmp/utility/git/` is read | What goes into a commit, staging, message format, scopes, approval |
| `.claude/rules/utility-github-action-rule.md` | Loaded when a file under `.github/` is read | What Actions is for, events, runner, permissions, pinned actions, approval |
| `~/.claude/output-styles/utility-shell-script-style.md` | Read on demand | Shell-script criteria |
| `~/.claude/skills/symfony-scripts-skill/` | Can be invoked | Audits this harness against reality and describes how to work through the handoff list |
| `~/.claude/docs/symfony-scripts-docs.md` | Read on demand | Audit evidence and the handoff list (`SS-n`) |
| `~/.claude/rules/symfony-scripts-rule.md` | Not loaded: its `paths` match only in a `~/.claude` session | Rules for the audit itself |
| `~/.claude/agents/symfony-scripts-reviewer.md` | Not usable | Empty placeholder; do not cite it |

### Checks to run after a change

| Check | What it tells you |
| --- | --- |
| `claude doctor` | Settings entries Claude Code rejects, and permission rules that do not work as written |
| `/code-review` | Defects in the change itself |
| `symfony-scripts-skill` | Drift between `CLAUDE.md`, `.claude/`, and the user scope |
| Official documentation | <https://code.claude.com/docs/en/settings>, <https://code.claude.com/docs/en/permissions>, <https://code.claude.com/docs/en/permission-modes> |
| `~/.claude/hooks/post-tool-use/utility-claude-code-frontmatter.sh --all` | Frontmatter defects in `.claude/**/*.md`. It has ten files to judge: the Claude Code settings rule, the three Git rules, the four Git skills, and the GitHub Actions rule and skill. The docs have no frontmatter |
| `~/.claude/hooks/post-tool-use/utility-git-commit-draft.sh <draft>` | Format defects in a commit message draft. Exit 0 passed, 2 a `[MUST]` item remains, 1 not checked |

## 3. Recursive self-improvement (RSI) in this repository

**Unattended runs (cron, `claude -p`, `/loop`, hooks) are not used.** There is little for a loop to refine: the root
`CLAUDE.md`, this memo, the Git workflow, the GitHub Actions guide, and `settings.json`. An automated loop must not edit
`settings.json` at all, because that is how it could widen its own permissions. The supervised loop in the user scope applies
instead: `symfony-scripts-skill` measures, a person decides, and the fix is made in a session opened in this repository.

| RSI component used elsewhere | Status here |
| --- | --- |
| Signal hooks (`utility-claude-code-rsi-signal.sh`) | Optional, not adopted. They need a new `hooks/` directory and wiring in `settings.json` |
| Correction memo: a line in `CLAUDE.md` that sends corrections to `.claude/tmp/utility/claude-code/rsi/inbox.md` | Recommended, not adopted. The root `CLAUDE.md` has no such line |
| Review | Manual, once a month: run `symfony-scripts-skill`, fix what it hands over, then run the checks in section 2 |
| Validation gate and runner (`rsi-validate.sh`, `rsi-run.sh`) | Not used; they only serve unattended runs |
| Default prompt for a bare `/loop` | Neither `.claude/loop.md` nor `~/.claude/loop.md` exists, so the built-in maintenance prompt runs. If both existed, the project file would win |

Adopting any of these is a user decision. A shell runner would also need its own protected-path and scope checks: its
`git` calls come from the shell, not from Claude, so the `ask` rules in `settings.json` would not cover them.

## 4. References

- RSI template for the other projects: `~/GitHub/products-ai/.claude/docs/utility-claude-code-docs.md`, section 7
- Scheduled tasks and `loop.md`: <https://code.claude.com/docs/en/scheduled-tasks>
- Skill precedence (a personal skill wins over a project skill with the same name): <https://code.claude.com/docs/en/skills>.
  On a machine that has `~/.claude`, its Korean `utility-git-{flow,branch,commit,recovery}-skill` therefore run instead of the
  English ones here. Both editions have the same steps, so change the Korean original first and port the change here
- `~/GitHub/tools-anthropic-claude/` is an old clone of the `~/.claude` remote (last commit 2026-10-31). Do not use it as
  evidence for what `~/.claude` contains
