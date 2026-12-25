---
name: utility-git-branch-skill
description: "Guides the user through creating, saving, continuing on another PC and cleaning up one branch, and through what to do when a branch script stops. Use for requests such as 'create a feature branch', 'save my work, I am switching PCs', 'continue on another PC', 'clean up branches', 'can I delete the backup branches', 'the script stopped', 'merge it with a pull request', 'worktree' or 'two sessions at once', in any language. The user runs the scripts. For the flow that brings a change into main use utility-git-flow-skill; for commits utility-git-commit-skill; for undoing or recovering something utility-git-recovery-skill."
---

# Git Branch Skill

Read the current branch state and tell the user which script to run and what it will change.
**This skill never runs the scripts itself.** They ask for menu input and most of them change `origin`, so the user runs them in a terminal or
as a VSCode task (`Utility - Git - …`). For work that stays on this PC, such as a temporary work tree or cleaning up `backup/`, show the
commands and run them after approval.

- `.claude/rules/utility-git-branch-rule.md` — names, who runs what, merging and history (source of truth)
- `.claude/docs/utility-git-branch-docs.md` — reading the state, pull requests, several PCs, several sessions, cleaning up remaining branches
- `scripts/utility/git/ABSTRACT.md` — what the scripts do and what to do when one stops

---

## Workflow

1. **Read the rules** above.

2. **Read the state.** Nothing here changes a branch. How to read the output is in section 1 of the reference document.

   ```bash
   git fetch origin
   git status --short --branch        # current branch, uncommitted changes, difference from origin
   git ls-remote --heads origin       # is there a develop, which supporting branches are open
   git worktree list                  # branches that other folders use
   ```

   - Without `develop` on `origin` the repository is in the main-only stage. Do not suggest a branch. When there is a reason for one, decide
     first with `utility-git-flow-skill` whether to move to Git-flow.
   - Changes that have nothing to do with this task may belong to another session or to the user. Say so before you suggest switching branches
     or running `stop.sh`.

3. **Choose what to do.** Scripts are relative to `scripts/utility/git/branch/`.

   | Request or state | Answer |
   | --- | --- |
   | Create a feature branch, or continue on one | `feature/start.sh` — enter the name. How to name it is in "Names" and "In this repository" in the rules |
   | Save the work and move (main-only stage) | Commit with `utility-git-commit-skill` and push after approval → `git pull --ff-only` on the other PC. Do not suggest `develop/stop.sh`: it creates `develop` |
   | Save the work and move (Git-flow stage) | The `stop.sh` in the folder of the current branch → `start.sh` on the other PC |
   | Give up without merging | The `reset.sh` in the folder of that branch — the commits stay under `backup/` on this PC |
   | Another PC reset the history, or `develop` has to go back to where `main` is | `develop/reset.sh` |
   | Merge through a pull request | Section 3 of the reference document — only a `feature`, base `develop`, with a merge commit |
   | Two sessions work on different branches | `git worktree`, section 5 of the reference document |
   | `backup/` branches have piled up, or a branch is left and nobody knows what it is | Show the list and the content with the commands in sections 6.1 and 6.3 of the reference document and delete only what the user picked and approved |
   | Go on with a branch that was not merged at a reset | Section 6.2 of the reference document — move it onto the new `main`, then push it |
   | Merge a feature, release, bring something into `main` | Go to `utility-git-flow-skill`, which has the checks before the merge |

4. **Tell the user**, briefly, and let them run it: the command (from the repository root) and what to enter, what changes on `origin`, and the
   next step.

5. **Verify.** Run the commands of step 2 again and say whether the result is as expected. If not, ask for the script output instead of
   guessing.

## When a script stopped

1. Find the message in the output and follow the matching row in `scripts/utility/git/ABSTRACT.md` → When a script stops.
2. Go through the printed commands in order. For a conflict, explain per file what differs, then guide through `git add` and `git commit`.
3. Have the user run the same script again; it continues from there.

Never suggest `git push --force`, `git branch -D`, `git reset --hard`, or piping menu input to get past a check `[MUST]`.
If the script itself looks wrong, do not fix it on the spot. Tell the user the command, its output, and what is wrong and why — item 1 of
`scripts/CLAUDE.md` → Git Utilities says where it is fixed.
