---
name: utility-git-flow-skill
description: "Checks whether the repository uses only main or Git-flow, then names the flow that fits a change (feature, release, hotfix, simple path), the checks before it goes into main, and the script the user runs. Use for requests such as 'which branch do I work on', 'merge develop into main', 'get this into main', 'prepare a release', 'version tag', 'urgent fix', 'hotfix', 'move to Git-flow', 'reset the history' or 'check the remaining branches before the reset', in any language. For creating or cleaning up a branch, or when a script stopped, use utility-git-branch-skill; for commits utility-git-commit-skill; for undoing something utility-git-recovery-skill."
---

# Git-flow Skill

Read the stage and the current state of the repository, choose **the flow that fits the change**, and name the checks before `main` and the
script the user runs. This skill never creates or merges branches. The scripts ask for menu input and most of them change `origin`, so the
user runs them in a terminal or as a VSCode task (`Utility - Git - …`).

- `.claude/rules/utility-git-flow-rule.md` — stages, flows, merge directions, versions (source of truth)
- `.claude/docs/utility-git-flow-docs.md` — steps of each flow, remaining branches at a reset, moving to Git-flow, reasons
- `scripts/utility/git/ABSTRACT.md` — what the scripts do, history reset

---

## Workflow

1. **Read the rules** — "The two stages" and "In this repository" in the rules above.

2. **Read the state.** Nothing here changes a branch.

   ```bash
   git fetch origin
   git status --short --branch
   git ls-remote --heads origin                               # is there a develop, which supporting branches are open
   git ls-remote --tags origin 'v*'                           # versions that went out
   git log --oneline --no-merges origin/main..origin/develop  # commits that are not on main yet (when develop exists)
   git log --oneline origin/develop..origin/main              # commits of main that develop lacks (when develop exists, normally none)
   ```

3. **Choose the flow.** If a request fits two rows, ask once. Scripts are relative to `scripts/utility/git/branch/`.

   **`origin` has no `develop` — main-only stage**

   | Request | Answer |
   | --- | --- |
   | Start working | Work on `main` as it is. When it is behind, `git pull --ff-only`; when the histories are not connected, `develop/reset.sh` |
   | Push the work so far | To keep the history, commit with `utility-git-commit-skill` and push after approval. To have one commit, go through "Before a reset" below, then the user runs `main/clear.sh` |
   | The history was reset — what about the other PCs | `develop/reset.sh` on each of them |
   | Develop features separately, release versions, or fix something urgent | Say whether the conditions for moving in "The two stages" are met. If so, point to "Moving to Git-flow" in the reference document |

   **`origin` has `develop` — Git-flow stage**

   | Request | Answer |
   | --- | --- |
   | Start working | `develop/start.sh`, then `feature/start.sh` for work that needs its own branch |
   | A feature is done | `feature/finish.sh` |
   | A version goes out | `release/start.sh` → checks → `release/stop.sh` → `release/finish.sh` |
   | A released version has an urgent bug | `hotfix/start.sh` → fix and check → `hotfix/stop.sh` → `hotfix/finish.sh` |
   | Changes go to `main` without a version | `main/merge.sh` |
   | The history of `main` is to be removed | Do not recommend it. Say what is lost according to the rules; if the user still wants it, go through the backup in `ABSTRACT.md` → Before the reset and then "Before a reset" below |

4. **Check before `main`.** Do this before naming `finish.sh` or `main/merge.sh` (in the main-only stage, before deploying or publishing), and
   report the result with it.
   - What goes in: `git log --oneline --no-merges origin/main..origin/<branch>`
   - The checks in "In this repository", actually run. A check that could not run is not a pass.
   - For a `release` or `hotfix`: does the version fit the changes (`X` breaking, `Y` feature, `Z` fixes)?

5. **Tell the user**, briefly, and let them run it:
   - The command (from the repository root) and what to enter (name or version)
   - What changes on `origin`: which branch gets what, which tag appears, what is deleted
   - How to undo it: pushed history stays. Make a reverting commit with `utility-git-recovery-skill` and bring it in through the same flow
   - The next script in the flow. Deploying and publishing need their own approval

6. **Verify.** Run the commands of step 2 again and say whether branches and tags are as expected. If not, ask for the script output instead of
   guessing. When a script stopped, go to `utility-git-branch-skill` → When a script stopped.

## Before a reset

When `main/clear.sh` removes the history, the branches left besides `main` can no longer be merged as they are. The script asks about each of
them too, but report them first so that the user can decide in advance.

1. Look at every branch except `backup/` with the commands in section 1 of the reference document → Deciding about the remaining branches at a
   reset. Look at the changes in other folders (`git worktree`) too.
2. Report for each branch: the last commit, uncommitted changes, commits that were not pushed, the number of commits and files that `main` does
   not have, and whether it can be merged. When no branch is left, say so.
3. Suggest a choice with the table in the same section. The user decides. When there is a `release` or `hotfix` that should go out with a version,
   name its `finish.sh` first.
4. The user runs `main/clear.sh`. Name the choices in the order of the menus (`dev` → `merge` or `do not merge` for each branch → `continue`).
5. Afterwards, go through what is left to do on the screen — `develop/reset.sh` on the other PCs, moving the branches that were not merged. If
   something was merged, run the checks in "In this repository" of the rules too.
