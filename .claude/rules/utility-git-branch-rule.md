---
paths:
  - "scripts/utility/git/**"
---

# Git Branch Rules

These rules are the source of truth for **creating, saving, merging and deleting a branch**.

**Division of labor (no duplication):** `utility-git-flow-rule.md` decides which branch a change starts from, when it goes into `main`, and how
versions and tags work. `utility-git-commit-rule.md` covers commits, their messages and their approval. What the scripts do and what to do when
one stops is in `scripts/utility/git/ABSTRACT.md`.

**Shared text:** several repositories use the same text up to "In this repository", and the same document and skill of this name. This is the
English edition. To change it, follow `scripts/CLAUDE.md` → Git Utilities (English Edition) `[MUST]`.

- `.claude/docs/utility-git-branch-docs.md` — reading the state, pull requests, several PCs, several sessions, cleaning up remaining branches
- `.claude/skills/utility-git-branch-skill/SKILL.md` — entry point for creating and cleaning up branches, and for a script that stopped
- `.claude/skills/utility-git-recovery-skill/SKILL.md` — entry point for undoing and recovering work
- `.claude/rules/utility-git-flow-rule.md` — stages, flows, merge directions, versions
- `.claude/rules/utility-git-commit-rule.md` — commits, messages, approval
- `scripts/utility/git/ABSTRACT.md` — script usage and what to do when a script stops

## Names

- `[MUST]` `feature/<name>` uses only lowercase letters, digits and hyphens. `release/<version>` and `hotfix/<version>` use only `X.Y.Z`.
- `[MUST]` `backup/` (copies made before something is moved or deleted), `wip/` (local tags set by a scheduled job) and `temp_branch`
  (temporary branch of `main/clear.sh`) are reserved. Do not use them for branches you work on and do not push them.
- `[SHOULD]` Give a `feature` one purpose and finish it within a few days. Split it when it grows.

## Running things and approval

- `[MUST]` Create, merge and delete branches with the `scripts/utility/git/branch/**` scripts. They put the merge, the tag, the back-merge and
  the deletion into one push and leave everything as it was when it fails. Work that stays on this PC (a temporary work tree, bringing a deleted
  branch back, cleaning up `backup/`) and cleaning up branches with names that the scripts do not handle use the commands in the reference
  document and the recovery skill.
- `[MUST]` The user runs the scripts, in a terminal or as a VSCode task. Claude names the command and the values to enter, and does not pipe
  menu input to get past a confirmation.
- `[MUST]` When a script stops, do not work around the check. Follow the message on the screen and `ABSTRACT.md` → When a script stops. Do not
  fall back to `git push --force`, `git branch -D` or `git reset --hard`.
- `[MUST]` Claude runs only the commands that the `utility-git-*` rules, reference documents and skills contain, or that a script says to run,
  exactly as printed. When a command changes files, branches, commits or `origin`, show what will change and get approval first.
- Commands that read the state (`git status`, `log`, `diff`, `branch --all`, `ls-remote`) and `git fetch` need no approval.

## Merging and history

- `[MUST]` Never delete `main` or `develop`. To move `develop` back to where `main` is, use `develop/reset.sh`.
- `[MUST]` Merge with a merge commit (`--no-ff`). In a pull request, use only "Create a merge commit" — squash and rebase merges do not keep
  the original commits, so the scripts cannot tell that the branch was merged and merge the same change again.
- `[MUST]` Never rewrite history that was pushed. The only exceptions are `main/rebase.sh` and `main/clear.sh`, run by the user, and
  moving a branch you did not merge at a reset onto the new `main` (section 6.2 of the reference document). Undo a pushed change with
  `git revert`.
- `[MUST]` Never use `git push --force` or `git push --tags` — they discard commits that another PC pushed, or push tags that were meant to
  stay local. If you have to push a tag by hand, name just that one: `git push origin v<version>`. Push a branch that was rewritten under the
  exception above only with `--force-with-lease=<branch>:<sha>`, naming the old commit on `origin`.

## Several PCs and several sessions

- `[MUST]` While another Claude session or the user is working in the same folder, do not switch branches and do not put the whole folder away
  with `git stash` or `--autostash` — the files they are editing change or disappear too. If you have to work apart, use a separate folder with
  `git worktree`.
- `[MUST]` To put only your own files aside, name them (`git stash push -- <file>…`). First check that `git diff --cached --name-only` lists no other
  file — what is staged goes into the stash even when you name paths, and can conflict with their files when you take it back.
- `[MUST]` Before you cancel a merge, rebase, revert or cherry-pick with `--abort`, check with `git status --short` that there are no changes of
  other work. They can be deleted too, so if there are any, follow section 3.4 of the recovery skill.
- `[MUST]` `stop.sh` and `main/clear.sh` commit **every** change in the folder. Before you name one of them, check with `git status` that no
  changes of other work are mixed in. If there are, tell the user.
- `[MUST]` When another PC has reset the history, do not merge it with `git pull`. Move this PC to the new history with `develop/reset.sh`.
- `[SHOULD]` Push before you leave and take the work on the other PC. In the main-only stage, push the approved commits and take them with
  `git pull --ff-only` — do not use `develop/stop.sh`, because it creates `develop`. In the Git-flow stage, push with the `stop.sh` of the branch
  and take it with `start.sh`.

## Backup branches

- `backup/<name>-<sha>` is a copy that exists only on this PC. It is not deleted automatically.
- `[MUST]` The user decides whether a backup can be deleted. Claude lists them, shows what they hold that `main` does not, and deletes only
  after approval.

## In this repository

- `[MUST]` `scripts/utility/git/**` is the English edition of the canonical copy in `~/.claude`. When you find a defect, do not fix it here: tell
  the user what is wrong and why (`scripts/CLAUDE.md` → Git Utilities).
- There are no scheduled snapshots (`wip/`) here. Git keeps no trace of uncommitted changes, so commit or push before you leave.
- `.claude/settings.json` asks before the commands that discard or publish work (`commit`, `push`, `reset`, `restore`, `switch`, `rebase`,
  `stash`, deleting a branch or a tag). `git merge`, `git pull`, `git revert` and `git cherry-pick` run without asking, so the approval in these
  rules is the only check there `[MUST]`.
