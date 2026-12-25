# Git-flow Operating Guide — Steps and Reasons

The steps of each flow and the reasons behind them. The rules are the source of truth; if the two disagree, follow the rules.
What the scripts do and what to do when one stops is in `scripts/utility/git/ABSTRACT.md` and is not repeated here.

- `.claude/rules/utility-git-flow-rule.md` — stages, flows, merge directions, versions (source of truth)
- `.claude/skills/utility-git-flow-skill/SKILL.md` — read the stage, choose a flow, check, name the script
- `.claude/docs/utility-git-branch-docs.md` — working with branches: pull requests, several PCs, several sessions
- `scripts/utility/git/ABSTRACT.md` — script usage and history reset

---

All script paths are relative to `scripts/utility/git/branch/`. The user runs the scripts.

## 1. The main-only stage

This is how a repository works when one person works on it, no versions go out, and all the work so far may be on `main`.

| Task | How |
| --- | --- |
| Start working | `git fetch origin`, then look at `git status --short --branch`. If another PC pushed something, take it with `git pull --ff-only` |
| Push and keep the history | Commit after the message is approved, then push after that is approved too: `git push origin main` |
| Push without keeping the history | The user runs `main/clear.sh` — after deciding which remaining branches to merge, it puts every change in the folder too into one commit that becomes the whole `main` |
| Another PC reset the history | `develop/reset.sh` — it creates no `develop` and moves only this PC to the new history. Put uncommitted changes aside with `git stash -u` first and take them back with `git stash pop` |
| A file from before the reset is needed | `utility-git-recovery-skill` |

### Deciding about the remaining branches at a reset

After a reset, the branches left besides `main` share no history with the new `main` and cannot be merged as they are. So `main/clear.sh` shows
the state of every branch except `backup/` and asks one by one whether to merge it. A branch whose commits are all in a branch chosen before is
merged and deleted with it, without a question. The same goes for the Git-flow stage. What the items on the screen mean is in `ABSTRACT.md` →
Deciding About the Remaining Branches.

| The work on that branch | Choose | What to do next |
| --- | --- | --- |
| It is done and may go into `main` | `merge` | Check the merged result. The branch is deleted and its commits stay under `backup/` on this PC |
| It is still in progress | `do not merge` | Move it onto the new `main` with the printed command and go on (branch document, section 6.2) |
| It can be dropped | `do not merge` | The branch stays, so delete it separately (branch document, section 6.3) |
| It is a `release` or `hotfix` that should go out with a version | `exit` | Release it with `finish.sh` first, then run the script again |
| Changes that belong in it are not committed yet | `exit` | Commit them in the folder that uses the branch, then run the script again. If that folder is not on a branch, create one first with `git switch -c <new branch>` |
| You do not know what it is | `exit` | No branch or commit has changed. Look at it with the commands below, then run the script again |

You can also look before you run it. These commands do not change your files or branches.

```bash
git fetch --prune --no-prune-tags origin
git branch --all --verbose --no-merged main        # branches with commits that main does not have. Leave out backup/
git worktree list                                  # branches that other folders use
git -C <folder> status --short                     # uncommitted changes in that folder
git merge-base main <branch>                       # no output: a branch from before an earlier reset, it cannot be merged
git log --oneline main..<branch>                   # commits that main does not have
git log --oneline <branch> --not --remotes=origin  # commits that were not pushed to origin
git diff --stat main...<branch>                    # files that a merge would change
```

Write a branch that exists only on `origin` as `origin/<name>`.

### Moving to Git-flow

1. Push all the work so far to `main`. That `main` is the starting point.
2. Bring every other PC to this `main`. A PC that still has the old scripts can delete `develop` (section 5).
3. The user runs `develop/start.sh`. It creates `develop` and pushes it to `origin`; from then on the repository is in the Git-flow stage.
4. If versions go out from this repository, make the first one with `release/start.sh` after changes have collected on `develop`. While `main`
   and `develop` are the same, the script says that there is nothing to release and does not start.
5. From now on, do not commit directly to `main`. Use `main/clear.sh` only when you really have to (section 3).

## 2. The Git-flow stage

```text
             v1.0.0                v1.1.0        v1.1.1
main      ------o---------------------o-------------o------>
                |                    /|\           /|
hotfix          |                   / | o---------o |
                |                  /  |             |
release         |           o-----o   |             |
                |          /          |             |
develop   ------o-----o---o-----------o-------------o------>
                 \   /
feature           o-o
```

The vertical lines from `main` down to `develop` are back-merges: what was released or fixed also goes into the next version.
In every flow, push with `stop.sh` before you leave; `start.sh` on another PC continues from there.

### 2.1 Building a feature (`feature`)

1. `develop/start.sh` — bring `develop` up to date.
2. `feature/start.sh` — enter a name. The name of an existing branch continues the work on it.
3. Work, and commit in meaningful units. Run `feature/stop.sh` when you leave.
4. If it takes more than a few days, take the changes of `develop` early to keep conflicts small: run `feature/start.sh` again. When the
   branch is behind, it prints the command that merges `develop`. Then push with `feature/stop.sh`.
5. When the checks pass, `feature/finish.sh` — merges into `develop` and deletes the branch.

### 2.2 Releasing (`release`)

1. `release/start.sh` — enter the version. From now on `develop` collects changes for the next version.
2. Check what goes in: `git log --oneline --no-merges origin/main..HEAD`.
3. On this branch, only fix bugs and update version numbers. New features go to `develop`.
4. Fix until the checks pass, then push with `release/stop.sh`.
5. `release/finish.sh` — merges into `main`, tags, merges back into `develop` and deletes the branch in one step. Deploying or publishing comes
   after that, separately.

### 2.3 Fixing an urgent bug (`hotfix`)

1. `hotfix/start.sh` — starts from `main`. Push the work in progress first, with the `stop.sh` of its branch. If the fix is already committed
   on `main`, bring it over with the `git merge` that the script prints.
2. Fix only the cause and run the checks. Other improvements go to `develop`.
3. `hotfix/stop.sh` → `hotfix/finish.sh` — merges into `main`, tags, and merges into `develop` too. If a `release` is open, it merges into
   that `release` instead, and `develop` gets the fix when the `release` is finished.

Even an urgent bug can go out as a `release` instead of a `hotfix` when everything on `develop` may go out.

### 2.4 Simple path (without versions)

`develop/start.sh` → work → `develop/stop.sh` → … → `main/merge.sh`. It leaves no tag; use a `release` when you need a point to return to.
`main/rebase.sh` gives a linear history, but it rewrites `develop`, so every other PC has to be adjusted once. Normally use `merge.sh`.

## 3. What not to do

These apply in the Git-flow stage. What not to do while working with a branch is in section 7 of the branch document.

| Do not | Why | Instead |
| --- | --- | --- |
| Commit directly to `main` | `develop` lacks the commit, so the next merge stops, and an unchecked change goes out at once | Start on `develop` or a `hotfix` |
| Merge a `feature` straight into `main` | It is never checked together with the other changes of the release | Go through `develop` and a `release` |
| Add a feature to a `release` | The checks never finish and the release slips | Put it on `develop` for the next version |
| Delete or move a tag that went out | The same version would name code that differs from what others already have | Fix it with the next version |
| Reset the history with `main/clear.sh` | Tags are no longer connected to the new `main`, and the merge commits that let you undo one feature are gone | Keep the history. If it has to be done, follow section 1 → Deciding about the remaining branches at a reset |

## 4. Reasons

Decided on 2026-12-24 after reading the sources. Two facts drove the choices: work moves between several PCs, and some of the repositories
that share these scripts release versions while others do not.

| Source | What this guide takes | What it does differently, and why |
| --- | --- | --- |
| [How we use Git-flow](https://techblog.woowahan.com/2553/) (Woowa Brothers, 2017, in Korean) | The five branch types, main versus supporting branches, `--no-ff` merges, pushing tags one by one, not changing the history of shared branches | `master` is called `main`. No forks (upstream and origin) and no squashing: everyone works in one `origin`, and the scripts use the commits to tell whether a branch is merged. The article describes no `hotfix` procedure, so that part follows nvie |
| [A successful Git branching model](https://nvie.com/posts/a-successful-git-branching-model/) (nvie, 2010) | Merge directions, choosing the version when the `release` starts, merging a `hotfix` into an open `release` instead of `develop` | In 2020 the author advised teams that deliver continuously to use a simpler workflow → the simple path covers changes that need no version, and the main-only stage covers repositories without versions |
| [Comparing workflows](https://www.atlassian.com/git/tutorials/comparing-workflows) (Atlassian) | The prefixes `feature/`, `release/` and `hotfix/`; only a `hotfix` starts from `main` | It calls Gitflow a legacy workflow and prefers trunk-based development → this guide only adopts short-lived `feature` branches |
| [GitHub flow](https://docs.github.com/en/get-started/using-github/github-flow) | Short, descriptive names; separate branches for unrelated changes; deleting a branch after the merge | Pull requests are optional: the scripts can merge without one, and only a `feature` that needs a review uses one |
| [Trunk-Based Development](https://trunkbaseddevelopment.com/) | Finishing short-lived branches within days; checking locally before integrating | It recommends itself over GitFlow, but a trunk must be releasable at any time. Moving to another PC means pushing unfinished work (`stop.sh`), so `develop` and `feature` exist |
| [Pro Git — Basic Branching and Merging](https://git-scm.com/book/en/v2/Git-Branching-Basic-Branching-and-Merging) | A clean work tree before switching branches, deleting merged branches, the order of resolving a conflict | — |

## 5. Known limits

- **A PC that still has the old scripts deletes `develop`.** Before 2026-12-24, `develop/start.sh` merged `origin/develop` into `main` and
  then deleted it. Move to Git-flow only after every PC has pulled `main` and has the new scripts. If `develop` was deleted meanwhile, the
  new `develop/start.sh` → `develop/stop.sh` brings it back.
- **The new `develop/start.sh` does not change `main`.** Starting work no longer brings anything into `main`; use `main/merge.sh` or a
  `release`.
- In the main-only stage, `feature/start.sh` and `hotfix/start.sh` tell you to run `develop/start.sh` first. Doing so changes the stage.
