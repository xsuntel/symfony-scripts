# Working with Git Branches — Reference

Commands and cautions for creating, continuing, merging and cleaning up a branch. The rules are the source of truth; if the two disagree,
follow the rules. What the scripts do and what to do when one stops is in `scripts/utility/git/ABSTRACT.md` and is not repeated here.

- `.claude/rules/utility-git-branch-rule.md` — names, who runs what, merging and history (source of truth)
- `.claude/skills/utility-git-branch-skill/SKILL.md` — entry point: read the state, name the script
- `.claude/docs/utility-git-flow-docs.md` — steps and reasons of each flow
- `scripts/utility/git/ABSTRACT.md` — script usage and what to do when a script stops

---

## 1. Reading the state

All of these only read. `git fetch` updates the remote-tracking branches (`origin/…`) and leaves the work files alone.

| Question | Command |
| --- | --- |
| Current branch, uncommitted changes, difference from `origin` | `git fetch origin`, then `git status --short --branch` |
| Which stage is it, and which supporting branches are open | `git ls-remote --heads origin` |
| Commits that are not on `main` yet (when `develop` exists) | `git log --oneline --no-merges origin/main..origin/develop` |
| Commits of `main` that `develop` lacks (when `develop` exists, normally none) | `git log --oneline origin/develop..origin/main` |
| Versions that went out | `git ls-remote --tags origin 'v*'` |
| Branches that another folder (work tree) uses | `git worktree list` |

The first line of `git status --short --branch` reads like this:

| Shown | Meaning | What to do |
| --- | --- | --- |
| `[ahead 2]` | Two commits are not pushed | Push before you leave |
| `[behind 3]` | Three commits are not taken yet | Take them before you work (`start.sh`; `git pull --ff-only` in the main-only stage) |
| `[ahead 1, behind 1]` | The two have diverged | Find the cause as described below |
| `[gone]` (appears after `git fetch --prune origin`) | The branch was deleted on `origin` | It was finished on another PC or on GitHub → the `reset.sh` of that branch |

When the two have diverged, `git merge-base HEAD origin/main` tells the cause:

- It prints nothing — another PC reset the history. Move over with `develop/reset.sh`.
- It prints a commit — two PCs committed separately. In the Git-flow stage, run the `start.sh` of the branch and follow the screen. In the
  main-only stage, put the commits of this PC on top with `git pull --rebase origin main`. Only commits that were not pushed are rewritten, so
  other PCs are not affected. If you took a file out of Git (`git rm --cached`), a rebase deletes it from the folder: commit that first and
  combine with `git merge -m "chore: merge origin/main into main" origin/main`.

In the main-only stage, `git pull` refuses and names the files when the commits to take and your uncommitted changes touch the same file
(`would be overwritten by merge`). Put only those files away and take them back afterwards. If another session is editing one of them, or the
first command lists other files, ask the user first. If it lists a file that you took out of Git, commit that before anything else: popping the
stash tracks it again, and the next commit gets what this PC has in it.

```bash
git diff --cached --name-only           # what is staged goes into the stash even when you name paths
git stash push -- <overlapping file>…   # for a new, untracked file: give it another name instead
git pull --ff-only
git stash pop                           # on a conflict, fix it, then git stash drop — a stash that conflicted is kept
```

## 2. The life of a branch

This is the order in the Git-flow stage. In the main-only stage, open no branch and work on `main` (section 1 of the flow document).

| Step | Script | What changes on `origin` |
| --- | --- | --- |
| Open | `<type>/start.sh` | `release` and `hotfix` push the new branch. `feature` changes nothing |
| Save | `<type>/stop.sh` | Commits every change in the folder and pushes it to that branch |
| Merge | `<type>/finish.sh` | The target branch gets a merge commit (`release` and `hotfix` also a tag) and the branch is deleted |
| Abandon | `<type>/reset.sh` | The branch is deleted. Unmerged commits stay under `backup/` on this PC |

- The automatic commits of `stop.sh` stay in the history after the merge. Commit meaningful units first with `utility-git-commit-skill`, then
  run `stop.sh`.
- How to undo something or bring a deleted branch back is in `utility-git-recovery-skill`.

## 3. Merging through a pull request

- Only a `feature` is merged through a pull request. Its base is `develop` — GitHub preselects `main`, so change it.
- Use only "Create a merge commit". After the merge, `feature/finish.sh` sees that the branch is merged and only cleans up.
- If a pull request was squash-merged by mistake, clean up with `feature/reset.sh` instead of `feature/finish.sh`. The original commits stay
  under the local `backup/`.
- Do not merge a `release` or `hotfix` on the pull request page: the tag and the back-merge would be missing. If you need a review, open a
  pull request for the comments and merge with `finish.sh`.

## 4. Continuing on another PC

In the main-only stage, push the approved commits with `git push origin main` before you leave, and take them on the other PC with
`git pull --ff-only`. Do not save with `develop/stop.sh` — it creates `develop` and so changes the stage.

In the Git-flow stage:

1. Before you leave, run the `stop.sh` of the current branch. If the recent commits at the end show `origin/<branch>`, the work is pushed.
2. On the other PC, run the `start.sh` of the same type. For a `feature`, enter the same name.
3. If you moved without `stop.sh`, follow `ABSTRACT.md` → If you moved to another PC without running `stop.sh`.

In either stage, when one PC reset the history with `main/clear.sh`, run `develop/reset.sh` on the others instead of `git pull` (`ABSTRACT.md` →
Moving Another PC to the New History).

## 5. Several sessions at the same time

A folder has only one current branch. When one session switches it, the files of every other session in that folder change too.

| Situation | How |
| --- | --- |
| Different files on the same branch | Sharing the folder is fine. Each session commits only the paths it changed (`utility-git-commit-rule.md` → What goes into a commit, and staging) |
| The same file | One session finishes before the other starts. Read the file again right before editing it |
| Different branches | Separate folders with `git worktree` |

```bash
git worktree add ../<repository>-<name> feature/<name>   # open an existing branch in another folder
git worktree list                                        # which folder uses which branch
git worktree remove ../<repository>-<name>               # delete a folder you no longer need. Stops when it has uncommitted changes
```

- The new folder lacks the files that `.gitignore` lists (`.env`, installed packages …). Prepare them when you need them.
- If the folder is inside the repository (the `.claude/worktrees/` of Claude Code, for example), add its path to `.gitignore`. Otherwise the
  scripts stop, because a commit would push only a link without the content.
- Move the folder with `git worktree move <folder> <new place>`. If the repository folder was moved and the link broke, run
  `git worktree repair`.
- The scripts also run inside that folder. They never move or delete a branch that another folder uses; they print the command to run there.
- In the main-only stage, two folders cannot both have `main` open. Open the new folder on a temporary local branch
  (`git worktree add ../<folder> -b <name>`). When it is done, merge it on `main` with `git merge --no-ff <name>` and delete the folder and the
  branch. Show these commands and run them after approval. If the history is reset before the merge, `main/clear.sh` asks whether to merge the
  branch, but the uncommitted changes in that folder are not included.

## 6. Cleaning up remaining branches

### 6.1 `backup/` branches

`reset.sh` and the scripts that move history create `backup/<name>-<sha>` before they delete anything. These branches exist only on this PC and
are not deleted automatically.

```bash
# What is there, and from when
git for-each-ref --sort=-committerdate --format='%(refname:short)  %(committerdate:short)  %(contents:subject)' refs/heads/backup
git branch --list 'backup/*' --merged origin/main   # fully contained in main, so safe to delete
git diff --stat origin/main <backup branch>         # for the rest, see how much the content differs
git branch -D <backup branch>                       # only what the user decided to delete
```

### 6.2 Branches you did not merge at a reset

A branch for which you chose `do not merge` in `main/clear.sh` is still on the old history. To go on working on it, move it onto the new `main`:
run the one-line command that the script printed at the end, exactly as printed. It merges the branch with the `main` from before the reset on
the old history, then puts the result on the new `main` as one commit. The original commits stay under `backup/`.

- **When there is a conflict:** fix it in the folder where you ran the command, run `git add -u && git commit --no-edit`, then go on from the
  next command of the same line.
- **To give up half way:** until the last `git switch -C`, the branch is unchanged. During a merge run `git merge --abort`, then go back with
  `git switch <branch>`.
- **A branch that another folder (`git worktree`) uses:** the command enters that folder and moves the branch there. Commit its uncommitted
  changes first.
- **To keep the commits apart instead of squashing them:** use the commands below, not the printed one. `<old main>` is the commit after the last
  `merge` in the printed command. A rebase does not move merge commits or what was edited in them, so use this only when the first command prints
  nothing.

```bash
git log --oneline --merges <old main>..<branch>
git branch backup/<name>-<sha> <branch>
git rebase --onto main <old main> <branch>
```

Even when you chose `merge`, a branch that another folder uses is not deleted and stays on the old history. To go on working in that folder,
first move it with the printed `git -C <folder> switch …`. Commits added without moving it cannot be merged next time.

A branch that was pushed to `origin` before is pushed like this after it was moved onto the new `main`.

| Branch | How to push it |
| --- | --- |
| `feature`, `release`, `hotfix` | Run the `stop.sh` of its folder. It stops and prints a command. Run it, then run `stop.sh` once more |
| Any other name | Look up the old commit on `origin` with `git rev-parse origin/<branch>`, then `git push --force-with-lease=<branch>:<old commit> origin <branch>` |

When Git refuses a push and suggests `git pull`, do not follow it — it brings the deleted history back.

### 6.3 Branches with names that the scripts do not handle

A temporary local branch or one from long ago cannot be deleted with a `reset.sh`. Look at it, then let the user decide.

```bash
git log --oneline main..<branch>                    # commits that main does not have. No output: nothing is lost when you delete it
git diff --stat main <branch>                       # when the histories are not connected, compare files instead of commits
git diff --name-only --diff-filter=A main <branch>  # files that only this branch has
git restore --source=<branch> -- <file>             # take out only the files you need
git branch -D <branch>                              # only what the user decided to delete
```

If it is on `origin` too, delete it with `git push --force-with-lease=<branch>:<checked commit> origin --delete <branch>`. The push is refused
when another PC has pushed a commit after you checked.

## 7. What not to do

| Do not | Why | Instead |
| --- | --- | --- |
| Delete `main` or `develop` | The branches of every other PC diverge | `develop/reset.sh`, which only moves it |
| Use squash or rebase merges | The scripts cannot tell that the branch was merged and merge the same change again | Merge commits |
| `git push --force` | Commits that another PC pushed disappear | The scripts overwrite only a commit they have checked |
| `git push --tags` | Tags meant to stay local are pushed | Push one tag at a time |
| Merge a reset history with `git pull --allow-unrelated-histories` | The deleted history comes back | `develop/reset.sh` |
| `git switch` in a folder that another session uses | The files of that session change | `git worktree` |
| Cancel with `git merge --abort` and the like in a folder with changes of other work | It can delete those changes too, without asking | `utility-git-recovery-skill`, section 3.4 |

## 8. Known limits

- GitHub branch protection can block scripts. By default it blocks force pushes and deletions, so protecting `main` stops `main/clear.sh`
  and protecting `develop` stops `main/rebase.sh`. "Require linear history" rejects merge commits and stops every `finish.sh` and
  `main/merge.sh`
  ([protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)).
- The scripts do not start in a clone that has only part of the history (`--depth`, `--single-branch`). Take everything with the printed
  command first.
- `stop.sh` checks only the names and sizes of new files. It does not catch a key written in code, so look for one with the commands in
  section 1 of the commit document.
