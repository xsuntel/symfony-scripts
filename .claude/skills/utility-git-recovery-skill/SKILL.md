---
name: utility-git-recovery-skill
description: "Finds the way to undo a commit, merge, branch or file change, or to get lost work back, saves the current state first, and restores after the user approves. Use for requests such as 'undo the commit', 'fix the last commit', 'revert this', 'restore a deleted branch', 'the file from before the history reset', 'go back to yesterday', 'my work is gone', 'the stash is gone' or 'I pushed a key', in any language. When a script stopped and the user wants to continue, use utility-git-branch-skill."
---

# Git Recovery Skill

Find out what has to be undone or recovered, save the current state first, then restore it in the way that fits.
Run commands that only read right away. For commands that change files, branches or commits, **show what will change and get approval first**
`[MUST]`.

- `.claude/rules/utility-git-branch-rule.md` — pushed history is never rewritten; `backup/` branches
- `.claude/rules/utility-git-commit-rule.md` — a reverting commit follows the same message rules
- `scripts/utility/git/ABSTRACT.md` — when a script stops, history reset, bundle backup

---

## 1. Save first

1. Until the work is back, do not run `git gc`, `git prune`, `git reflog expire`, `git stash clear`, `git clean` or `git reset --hard` `[MUST]`.
   They can remove what you are looking for forever.
2. Read the state.

   ```bash
   git status --short --branch
   git stash list
   git branch --list 'backup/*'
   git tag --list 'wip/*' | tail -5                 # only in repositories with scheduled snapshots
   git reflog show HEAD --date=iso | head -20       # where HEAD has been on this PC
   ```

3. When you find the commit, give it a name first: `git branch backup/<name> <commit>`. A commit without a name can be removed by `git gc` after
   the default 30 days.

## 2. Which situation

| Situation | Section |
| --- | --- |
| Change or undo a commit that was not pushed | 3.1 |
| Undo a pushed commit | 3.2 |
| Undo a whole merged feature, or bring it back later | 3.3 |
| Give up a merge, rebase, revert or cherry-pick that is in progress | 3.4 — `--abort` can also delete changes of other work |
| A released version is wrong | Do not delete the tag. Go back to the previous tag in the deployment, and fix the code with a `hotfix` (`utility-git-flow-skill`) |
| Bring a deleted branch back | 4.1 |
| Get a file or commit from before a history reset | 4.2 |
| Uncommitted changes are lost | 4.3 |
| A key or password was pushed | 5 — **revoke the key first** |

## 3. Undoing

### 3.1 Commits that were not pushed

This applies only to commits that `git log --oneline @{upstream}..HEAD` lists. A commit that is not on that list was pushed: go to 3.2. An error
that there is no upstream means that the branch was never pushed.

| Task | Command |
| --- | --- |
| Change only the message (what is staged stays staged) | `git commit --amend --only -F ./.claude/tmp/utility/git/commit-message-draft.md` |
| Add a forgotten file (only the named path goes in) | `git add <path>` → `git commit --amend --no-edit -- <path>` |
| Undo the commit and keep the changes staged | `git reset --soft HEAD~1` |

### 3.2 Pushed commits

Add a commit that **does the opposite** instead of removing history. The automatic message (`Revert "…"`) does not follow the commit rules, so
revert without committing and write the message yourself.

```bash
git diff --cached --name-status     # has to be empty; if it is not, see below
git show --stat <commit>            # look first at what will be undone
git revert --no-commit <commit>     # the reverted content is staged. To give up, see 3.4
```

What the first command lists belongs to other work. Have it committed first, or name the reverted paths when you commit so that nothing gets
mixed in.

Commit with `utility-git-commit-skill`: subject `revert: <summary>`, and `This reverts commit <commit>.` on the first line of the body.
Do this on `main` in the main-only stage, and on `develop` in the Git-flow stage (on a `hotfix` for a released version).

### 3.3 A merged feature

1. Find the merge commit.
   - Git-flow stage: `git log --merges --oneline --grep '<branch name>' origin/develop`. If it was merged in the main-only stage, search
     `origin/main`.
   - A branch that was merged during a reset (`main/clear.sh`) is not on `main` any more. Only the PC that ran the reset can find it, with
     `git log --walk-reflogs --merges --format='%h %gd %s' HEAD | grep '<branch name>'`. The steps below also work for a commit that is not
     connected to `main`.
2. Follow 3.2, but undo all changes of that feature at once with `git revert --no-commit -m 1 <merge commit>`. Without `-m 1`, Git refuses.
3. **To bring the feature back later, revert the reverting commit first** (`git revert --no-commit <reverting commit>`). Merging the branch
   again prints `Already up to date` and brings nothing in, because for Git those commits are already merged.

### 3.4 Giving up what is in progress

`--abort` also deletes changes of other work, without asking. Merge, revert and cherry-pick delete staged changes, and rebase deletes every
uncommitted change in tracked files.

1. `[MUST]` Look in `git status --short` for files that have nothing to do with this.
2. If there are none, run the `--abort` command that `git status` shows.
3. If there are, do not run `--abort`.
   - Revert or cherry-pick: put only the paths that it changed back and end that state.

     ```bash
     git restore --staged --worktree -- <changed path>…
     git revert --quit                                 # for a cherry-pick: git cherry-pick --quit
     ```

   - Merge or rebase: tell the user. Copy those files somewhere else before `--abort`, or resolve the conflict and go on to the end.

## 4. Recovering

### 4.1 A deleted branch

| How it was deleted | Where the commits are |
| --- | --- |
| `reset.sh`, or `merge` chosen in `main/clear.sh` | The branch `backup/<name>-<sha>` |
| `finish.sh` (it was merged) | The second parent of the merge commit: find it with `git log --merges --oneline --grep '<branch name>' origin/develop`, then `<merge commit>^2` |
| `git branch -D` by hand | The `(was <sha>)` it printed, or `git reflog show HEAD --date=iso \| grep '<branch name>'` |
| `develop` disappeared from `origin` | The user runs `develop/start.sh`. If this PC still had a `develop`, it is pushed only after `develop/stop.sh` too |

Bring it back with `git branch feature/<name> <commit>`, which does not change the files in the folder. The user continues it by typing the same
name into `feature/start.sh` and pushes it with `feature/stop.sh`. To change a feature that is already merged, do not bring the branch back but
open a new `feature`.

### 4.2 Before a history reset

`main/clear.sh` does not delete commits; it puts one new commit in their place. The old commits stay around for a while.

| Where | What to look at |
| --- | --- |
| The PC that ran the reset | `git reflog show HEAD` — every reset leaves one commit with all the files of that moment |
| Another PC that ran `develop/reset.sh` | The branch `backup/main-<sha>` |
| Another PC that has not moved over yet | Its local `main`, or `git reflog show origin/main` |
| A bundle was made before the reset | The restore commands in `ABSTRACT.md` → Before the reset |

Find out when one file changed. This prints only the moments when its content changed, as `<file hash> <commit> <time>`.

```bash
FILE=<path>
git log --walk-reflogs --date=iso --format='%H %gd' HEAD | while read -r sha at; do
  printf '%s %s %s\n' "$(git rev-parse --short "$sha:$FILE" 2>/dev/null || echo '(none)')" "$(git rev-parse --short "$sha")" "$at"
done | awk '$1 != last {print; last = $1}'
```

```bash
git show <commit>:<path>                    # look at the old content
git diff <commit> -- <path>                 # compare it with the current file
git restore --source=<commit> -- <path>     # put only that file back to the old content
```

`git restore` overwrites the current file without asking. If the file has uncommitted changes, make a copy first `[MUST]`.

### 4.3 Uncommitted changes

Check from the top. What was never added with `git add` and never committed is not in Git.

| Where it may be | How to look |
| --- | --- |
| Files that Claude changed in this session | The user goes back with `/rewind` (or `Esc` twice while the input is empty). Files changed only by shell commands are not there |
| A scheduled snapshot `wip/<time>` | Look with `git diff wip/<time> -- <path>`, then `git restore --source=wip/<time> -- <path>` |
| A dropped stash | Find it with the first command below, then `git stash apply <commit>` |
| Content that was only staged | Find it with the second command below, then `git cat-file -p <hash> > <new file>` |
| The editor | The local history in the VSCode Timeline, one entry per save. For a deleted file, run `Local History: Find Entry to Restore` from the command palette |

```bash
# find stashes among the commits that lost their name
git fsck --no-reflogs --unreachable --no-progress | awk '$2 == "commit" {print $3}' \
  | while read -r sha; do git log -1 --format='%h %ci %s' "$sha"; done | grep -E ' (WIP on|On) '
# find a file that was only staged by a phrase it contains
git fsck --no-reflogs --unreachable --no-progress | awk '$2 == "blob" {print $3}' \
  | while read -r sha; do git cat-file -p "$sha" | grep -qF '<phrase you remember>' && echo "$sha"; done
```

## 5. When a key or password was pushed

1. **Revoke the key and issue a new one.** Do this first. Removing it from the history does not replace revoking it — on GitHub, old commits can
   stay reachable by their hash, in pull requests, and in clones and forks
   ([official guide](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository)).
2. Take the value out of the file, move it to an environment variable or a secret manager, and commit. When the whole file is secret, add it to
   `.gitignore` and stop tracking it with `git rm --cached <path>`. After approval, commit both changes together right away: if they go into a
   `git stash` instead, popping it tracks the file again.
3. See when it went in: `git log --all --oneline -- <path>`. Do not search for the value itself — that leaves the key in the command history and
   on the screen.
4. A revoked key is useless even if it stays in the history, so you can stop here. For a value that cannot be revoked, such as personal data, the
   user decides whether to remove it from the history.
   - Main-only stage: the user runs `main/clear.sh`, and every other PC moves over with `develop/reset.sh`. Pushing old history again brings the
     value back.
   - Git-flow stage: rewrite the history with `git filter-repo` and clone the repository again on every PC. Ask GitHub Support about cached views.
   - The `backup/` branches, `wip/` tags and reflogs on this PC have to go too. That cannot be undone, so show the list and ask for approval
     separately.

Never copy the value to the screen, a document or a commit message `[MUST]`.

## 6. Afterwards

1. Check the result with `git status --short --branch` and the content of the recovered file.
2. Do not delete the `backup/<name>` you made for the recovery right away. The user decides when it can go (`utility-git-branch-docs.md`,
   section 6).
3. Say in one line what was almost lost and, if there is one, how to keep it from happening again (commit often, make a bundle before a reset …).
