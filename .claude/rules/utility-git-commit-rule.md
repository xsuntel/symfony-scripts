---
paths:
  - ".claude/tmp/utility/git/commit-message-draft.md"
  - ".claude/tmp/utility/git/commit-message-review.md"
---

# Git Commit Rules (Conventional Commits)

These rules are the source of truth for what goes into one commit, how its message is written, and when it is committed.

**Division of labor (no duplication):** the **order** from staging to committing is in the skill `utility-git-commit-skill`, and the examples
are in the reference document. Which branch to commit on is in `utility-git-flow-rule.md`. This file repeats none of that.

**Shared text:** several repositories use the same text up to "In this repository", and the same document and skill of this name. This is the
English edition. To change it, follow `scripts/CLAUDE.md` → Git Utilities (English Edition) `[MUST]`.

- `.claude/skills/utility-git-commit-skill/SKILL.md` — entry point: stage → write and review → approval → commit
- `.claude/docs/utility-git-commit-docs.md` — staging commands, type table, subject and body examples
- `.claude/rules/utility-git-flow-rule.md` — the branch to commit on
- `.claude/skills/utility-git-recovery-skill/SKILL.md` — changing or undoing a commit

## What goes into a commit, and staging

- `[MUST]` One commit has one purpose. Split changes that somebody may want to undo separately.
- `[MUST]` Stage **by naming the paths** that this task changed. Do not use `git add -A`, `git add .` or `git commit -a` — files that another
  session or the user is editing in the same folder would go in too. Only the scripts that the user runs (`stop.sh`, `main/clear.sh`) commit the
  whole folder.
- `[MUST]` Look first at what is already staged (`git diff --cached --name-status`). Leave what does not belong to this task as it is, and name
  the paths when you commit so that nothing gets mixed in (`git commit -F <draft> -- <path>…`). A commit that names paths takes the **current
  content of the files**, not the staged content. Use it only when those paths have no unstaged changes
  (`git diff --name-only -- <path>…` prints nothing).
- `[MUST]` Never commit a secret. Check both the file names (`.env*`, keys, certificates, credentials) and the changed content, without
  printing the values.
- `[MUST]` Never change a commit that was pushed (no `--amend`, no `rebase`). Make a new commit instead.

## Language (not negotiable)

- Commit messages are in **English, subject and body**. Explanations to the user follow `CLAUDE.md` → Response Constraints.

## Format

- The subject is `type(scope): subject` or `type: subject`. A breaking change has `!` before the colon (`type(scope)!: subject`). If it needs
  more explanation, add a one-line `BREAKING CHANGE:` footer.
- **Allowed types:** `feat`, `fix`, `refactor`, `perf`, `style`, `test`, `docs`, `build`, `ci`, `chore`, `revert`.
- `[MUST]` The type matches the nature of the change. If a new feature was labeled `chore`, write it again.
- `[MUST]` `BREAKING CHANGE:` is the only footer. No harness signatures (`Co-authored-by`, `Claude-Session`) and no issue trailers (`Refs:`,
  `Closes:` …).

## Choosing the scope

- Take the scope from the top-level area of the changed paths. The list is in "In this repository".
- When a change covers several areas, take the one with the most weight or leave the scope out.
- When a new top-level area appears, add it to that list and to the scope list of the guard in the same change.

## Subject and body

- Subject: at most 72 characters, imperative present tense, no period and no issue number (`(#123)`) at the end.
- Body: at most 3 lines, each wrapped at 72 characters, plain text without Markdown. Say **why** rather than what. A `BREAKING CHANGE:` footer
  does not count toward the 3 lines. Put a blank line before it, keep it on one line of at most 72 characters, and tell the user why it is
  there.
- For wording that these rules do not settle (vocabulary, whether to use a scope), follow the majority of the last 10 commits
  (`git log -10 --oneline`) that keep this format. Leave out the automatic commits listed in "Committing and approval". When a reset left no
  commits to follow, use the examples in the reference document.

## Facts (not negotiable)

- `[MUST]` Every claim in the subject and body can be verified in the diff that is committed (`git diff --cached`). Write it again when it
  mentions a change that is not in the diff, or when you guessed.

## Quality gate (before every commit)

- The severities are `[MUST]`, `[SHOULD]` and `[CONSIDER]`. Only `[MUST]` blocks a commit. When you are not sure, do not let it pass — write it
  again.
- **The guard judges the format.** Where it is, is in "In this repository". This is the only list of its items and severities — other documents
  point here instead of copying it.
  - `[MUST]` — empty file · subject format and allowed types · subject longer than 72 characters · period or issue number at the end of the
    subject · anything but printable ASCII (Hangul, em dash, smart quotes, tab) · Markdown (code fence, heading, bullet, quote,
    `**emphasis**`) · any trailer other than `BREAKING CHANGE:` (`*-by`, `Claude-Session`, `Refs`, `Closes`, `Fixes`, `Resolves`, `See-also`) ·
    not exactly one blank line between subject and body · body longer than 3 lines
  - `[SHOULD]` — a scope that is not on the list · a body line longer than 72 characters · blank lines at the end of the file
  - Exit codes — `0` passed · `2` a `[MUST]` item is left · `1` could not check. `1` is not a pass.
- **What the guard cannot see is judged by the model or a person** — the facts · the choice of type and scope · whether it is really English ·
  imperative present tense · the reason in the body · notation the guard does not catch (numbered lists, tables, indented bullets).
- When these rules change, change the guard in the same change. Never put a criterion only into the guard.

## Committing and approval

- `[MUST]` Show the message and commit **after the user approves it**. A passed review says that the message is right; it is not approval to
  commit.
- `[MUST]` Approval to commit is not approval to push. Ask for every repository separately.
- When the user already gave the message (`git commit -m`), skip writing and reviewing. Still check the staging and look for secrets.
- **Commits made by the scripts and by Git are not judged and do not count as precedent** — `chore: save work in progress from <host> (<date>)`,
  `chore: merge <branch> into <branch>`, `chore: squash <branch> onto the new main`,
  `chore: stop tracking local files` and `chore: initial reset`, which
  `scripts/utility/git/branch/**` creates or prints as part of a command, and the merge messages of Git and GitHub (`Merge …`).

## In this repository

**Scopes.** Leave the scope out when only other root files changed (`README.md`, `CLAUDE.md`, `.gitignore`, `.gitattributes`, `.env.app` …):
`docs: …`, `chore: …`. Changes under `.github/workflows/` have the type `ci` and no scope.

| Scope | Paths |
| --- | --- |
| `scripts` · `diagram` · `tools` | `scripts/**` · `diagram/**` · `tools/**` |
| `vscode` · `idea` | `.vscode/**` · `.idea/**` |
| `rules` · `skills` · `docs` | The folder of the same name under `.claude/` |
| `config` | `.claude/settings.json` · `.claude/scripts/**` |

- **Guard:** this repository has none of its own. On a machine that has `~/.claude`, run
  `~/.claude/hooks/post-tool-use/utility-git-commit-draft.sh <draft>`. Without it, go through the list in "Quality gate" by hand. That guard
  also holds the scopes of this repository. Only a session in `~/.claude` changes it, so tell the user when you add or remove a scope here.
- **Writing and reviewing:** there are no commit agents. One session writes and reviews, in the order of the skill.
- `.claude/settings.json` asks before `git commit`, but the prompt only shows the command, not the message in the draft file. Show the message
  and the file list first `[MUST]`.
