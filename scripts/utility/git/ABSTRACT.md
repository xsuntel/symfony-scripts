# Git Configuration and Workflow Utilities

How to use the Git settings and the `scripts/utility/git/**` scripts.
This directory is the **English edition** of `~/.claude/scripts/utility/git/` — the behavior is the same, the comments and messages are
always English. The order of changes is in `scripts/CLAUDE.md` → Git Utilities.
Which branch a change starts from and when it goes into `main` is in `.claude/rules/utility-git-flow-rule.md`. What to follow while
working with a branch is in `utility-git-branch-rule.md`.

## Git Configuration

### Global

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main

git config --global --list
```

The scripts read the default branch from `origin/HEAD`. Only when that is missing do they fall back to `init.defaultBranch`, then to
`main`. After changing the default branch on GitHub, run `git remote set-head origin --auto` once on every PC.

### Authentication

Authenticate to GitHub with an SSH key (create, register and sign: `AUTHENTICATION.md`). If you need HTTPS, use `cache`, which keeps
the token in memory only.

```bash
# Only when you use HTTPS - keep the token in memory for one hour
git config --global credential.helper 'cache --timeout=3600'

# Show the active helpers and the files that set them
git config --show-origin --get-all credential.helper

# Remove a helper that is set for this repository only
git config --local --unset credential.helper
```

> ⚠️ Caution: do not use `credential.helper store` — it writes the token to `~/.git-credentials` in **plain text**. If you already
> did, change the helper, delete that file, and revoke the token on GitHub.

### Local

```bash
git config --local core.editor vi
git config --local core.autocrlf input   # Linux · macOS · WSL2
git config --local color.ui true
git config --local format.pretty oneline
git config --local pull.rebase merges    # keep merge commits that are not pushed yet
git config --local push.default simple

git config --local --list
```

- `.gitattributes` (`* text=auto eol=lf`) decides the line endings. `core.autocrlf input` points in the same direction.
- Even with `pull.rebase merges`, edits made by hand inside a merge commit can be lost by `git pull`. When a branch has diverged from
  `origin`, use the command that the script prints.
- `_config.sh` applies the local settings above plus `core.autocrlf input` (global and local). The three platform
  `deploy/dev/**/deploy.sh` entry points and `tools/ide/tutorial.sh` source it.
- If Git reports `detected dubious ownership`, register the folder with `git config --global --add safe.directory <repository path>`.
  Git ignores a `safe.directory` set with `--local`.

### Branches

```bash
git branch                               # list
git switch <branch>                      # switch
git branch -m <old name> <new name>      # rename
git branch -d <branch>                   # delete - refuses when there are unmerged commits
```

## Workflow (Git-flow)

A repository that has no `develop` yet works on `main` and uses only `main/clear.sh` and `develop/reset.sh` from these scripts. The first
run of `develop/start.sh` creates `develop`, and the workflow below applies from then on.

`main` and `develop` always exist. `feature`, `release` and `hotfix` are created when needed and deleted when finished.

```text
feature/<name>      develop ──▶ feature ──▶ develop
release/<version>   develop ──▶ release ──▶ main (tag v<version>) ──▶ develop
hotfix/<version>    main    ──▶ hotfix  ──▶ main (tag v<version>) ──▶ develop (release if one is open)
```

| Task | Order |
| --- | --- |
| Build a feature | `develop/start.sh` → `feature/start.sh` → work → `feature/stop.sh` → … → `feature/finish.sh` |
| Release a version | `release/start.sh` → bug fixes, version numbers → `release/stop.sh` → … → `release/finish.sh` |
| Fix an urgent bug | `hotfix/start.sh` → fix → `hotfix/stop.sh` → `hotfix/finish.sh` |
| Work alone without versions | `develop/start.sh` → work on `develop` → `develop/stop.sh` → … → `main/merge.sh` |

In every flow, run **`start.sh` before you start working and `stop.sh` when you leave** to continue on another PC.

### Scripts

The paths below are relative to `scripts/utility/git/branch/`. Run them from the repository root, for example
`./scripts/utility/git/branch/develop/start.sh`, or through the `Utility - Git - …` tasks in `.vscode/tasks.json`.

| Script | What it does |
| --- | --- |
| `develop/start.sh` | Updates `develop` from `origin/develop` and merges in the commits only `main` has, on this PC (`develop/stop.sh` pushes them). If there is no `develop`, creates it from `main` and pushes it. `main` is not changed |
| `develop/stop.sh` | Commits every change (`git add -A`, `chore: save work in progress from <host> (<date>)`) and pushes to `origin/develop`. Changes started on `main` are taken to `develop` and saved there. At the end it reports commits that were never pushed on `main` or on the branch you left |
| `develop/reset.sh` | Cleans local artifacts and moves a `develop` (local and origin) that is already merged into `main` to `origin/main`. It is not deleted. History from before a reset is kept under `backup/` first. When `origin` has no `develop`, none is created: only `main` on this PC (and a local `develop` that is left) moves to `origin/main` |
| `feature/start.sh` | Creates `feature/<name>` from `origin/develop`. The name of an existing branch continues the work on it |
| `release/start.sh` · `hotfix/start.sh` | Creates `release/<version>` from `origin/develop`, or `hotfix/<version>` from `origin/main`, and pushes it right away. If one is already open, continues on it |
| `feature/stop.sh` · `release/stop.sh` · `hotfix/stop.sh` | Commits every change on the current branch and pushes it. Does not switch branches |
| `feature/finish.sh` | Merges the `feature` into `develop` with a merge commit and deletes it (local and origin) |
| `release/finish.sh` | Merges the `release` into `main`, tags it `v<version>`, merges back into `develop`, and deletes the `release` |
| `hotfix/finish.sh` | Merges the `hotfix` into `main`, tags it `v<version>`, merges back into the open `release` (`develop` if there is none), and deletes the `hotfix` |
| `feature/reset.sh` · `release/reset.sh` · `hotfix/reset.sh` | Deletes the branch (local and origin) without merging it. Unmerged commits are kept under `backup/` on this PC |
| `main/merge.sh` | Merges `develop` into `main` with a merge commit and moves `develop` to that commit too. Adds no tag |
| `main/rebase.sh` | Rebases `develop` onto `origin/main` and fast-forwards `main`, so the history stays linear. It is undone if the files then differ from `develop`. When it rewrites `develop`, it prints what to do on the other PCs |
| `main/clear.sh` | ⚠️ Shows every branch left besides `main` one by one and asks whether to merge it, then replaces the whole history of `main` with one commit and force-pushes it. Moves `develop` to that commit if it exists → History Reset |

- **Run them yourself in a terminal.** Each one opens a `dev`/`exit` menu (choose by number). Scripts that merge, delete or move
  something then show what they will do and ask once more. With no input (Ctrl-D, non-interactive run) they stop with
  `Nothing was selected` or `Not confirmed` and change no branch or commit.
- **All of them except `feature/start.sh` can change the remote repository.** Claude does not run them without the user's approval;
  the user runs `main/clear.sh`.
- The commit made by `stop.sh` stays in the history after the merge. For meaningful commits, commit by hand and then run `stop.sh` — it
  pushes existing commits too.
- Versions are written `X.Y.Z`. With just Enter, a `release` takes `X.(Y+1).0` and a `hotfix` takes `X.Y.(Z+1)`, counted from the last
  `v*` tag on `origin`.
- Tags are pushed one by one, like `git push origin v<version>`. Do not use `git push --tags`: it also pushes tags meant to stay local.

### Local cleanup (this repository only)

`develop/reset.sh` and `main/clear.sh` source `scripts/_project.sh` **after the confirmation menu**. It deletes generated files
(`vendor/`, `var/`, lock files … — the full list is in `scripts/CLAUDE.md`). On Linux `main/clear.sh` then empties the trash of this PC
(`~/.local/share/Trash`). What these two steps delete does not come back, not even when the script undoes its own work. When you choose
`exit`, neither of them runs.

`main/clear.sh` does two more things right after the `dev` menu, **before** the checks. On macOS it removes `.DS_Store` files, so that they
do not count as uncommitted changes. On Linux it reports a leftover `/etc/sudoers.d/${USER}` with a `[ WARN ]` — a Git utility never
edits sudoers.

### What the scripts protect

| Risk | Protection |
| --- | --- |
| A non-interactive run or a typo merges or deletes something | Without a choice in the menu they stop. Merging, deleting and moving show the commits first and ask once more |
| An unfinished merge or rebase, commits on a detached HEAD, or uncommitted changes get mixed in or lost | They check first, stop, and tell how to save the work on the current branch |
| A failure half way leaves a local branch half merged | The merge is made off the branches (detached HEAD). Local branches move only after `origin` has accepted the push. `main/clear.sh` merges on a temporary branch and, when it fails, puts the files and what was staged back as they were at the start too. If Git left half-written files, for example in a folder it cannot write to, they are listed. When the push command ends with an error, it checks again whether `origin` has the commit before it undoes anything |
| The merge is pushed but the tag or the back-merge is missing | Merge, tag, back-merge and branch deletion go in one push (`--atomic`). If any part is refused, `origin` stays as it was |
| Branches or files change while the menu is open | If the state differs from when the menu was shown (an automatic fetch by the editor, a commit in another window), they stop and change no branch or commit. Work that another PC pushes after that is safe too: history is rewritten and remote branches are deleted only with a `--force-with-lease` that names the checked commit. `main/clear.sh` merges and deletes only the commits it showed for the confirmation. When something else switches the branch of this folder, commits in it, or moves `main` during the run, it stops without undoing anything. Further edits to a file that was already in the list of changes are not noticed; the commit takes the file as it is at that moment |
| A file on this PC that `.gitignore` lists (`.env` …) is overwritten | Git replaces such a file with the committed one without asking. If the commits to take contain a file or folder of the same name, or this cannot be checked, they stop before they start. When one side renamed a folder, Git can move new files of the other side into it; this is turned off for the merges, because it would write to places that were not checked |
| Commits pushed by another PC, or commits only on this PC, are left out of a merge | They stop when the branch has diverged from `origin` or has commits that were never pushed. `develop/stop.sh` also reports commits left on `main` or on the branch you came from |
| A branch that was finished on another PC or on GitHub comes back | A branch that was deleted on `origin` is not pushed again; they tell what to do instead |
| A rebase drops what was edited inside a merge | The rebase is undone if any file differs from `develop`. When a diverged branch has merge commits, they print a `git merge` instead of a rebase |
| A fix that is only on `main` (a hotfix) is missing from the next release | A `develop`, `release` or `hotfix` that lacks commits of `main` is not merged |
| Versions repeat or go backwards | Only one `release` and one `hotfix` can be open, and a version must be higher than the last tag |
| Tags meant to stay on this PC are pushed or deleted | Only version tags are pushed. Other tags are neither pushed nor deleted, even on a PC where `push.followTags` or `fetch.pruneTags` is on |
| Old history from before a reset comes back | Without shared history with `main`, nothing is pushed or merged. A clone that has only part of the history (`--depth`, `--single-branch`) cannot tell whether the history is shared, so they do not start there |
| Only after the reset you notice a branch that was not merged | `main/clear.sh` shows every branch left besides `main` and `backup/`, whatever its name. When a branch has commits that `main` does not have, it asks whether to merge it, then lists all choices and asks for a last confirmation |
| Unmerged work is deleted | `reset.sh` and `main/clear.sh` create a local `backup/<name>-<sha>` branch first |
| A branch that another work tree (`git worktree`) uses is moved or deleted | It is not moved; they print the command to run for that folder. `reset.sh` stops before it changes anything |
| Secrets or huge files are pushed by `git add -A` | The names (`.env*`, `*.pem`, `*.key`, `id_ed25519*`, `credentials.json` …, ignoring case) and sizes (over 100 MiB, except Git LFS files) of new files are checked first, and so are files taken out with `git rm --cached` that `.gitignore` does not list. **The contents are not read**, so a key written in code is not caught |
| Another repository or work tree inside the repository is pushed as a mere link, without its content | If `.gitignore` does not list such a folder, they stop and commit nothing |
| A file taken out of Git (`git rm --cached`) is tracked again or deleted from the folder | Popping a `git stash` tracks it again, and `git pull --rebase` deletes it. When there is such a file, they print the command that commits this first and one that combines with `git merge` |

### When a script stops

Your work is not lost. Take the action on the screen and run the same script again; it continues from there.

| Message | Cause | Action |
| --- | --- | --- |
| `A git operation is in progress` · `There are unresolved conflicts` | An unfinished merge, rebase, cherry-pick … A commit now would push the conflict markers (`<<<<<<<`) | Finish or abort it as the Git output below the message says. Look at `git status` first: `--abort` also deletes other changes staged since it started (for a rebase, every uncommitted change in tracked files) |
| `HEAD is on a commit that no branch has` | You committed on a detached HEAD, or closed a script in the middle of a merge | `git switch -c <new branch name>` to keep the commit, otherwise `git switch develop` |
| `There are uncommitted changes` | They would follow you to another branch | Save them with the `stop.sh` shown on the screen. If they belong to the branch you are going to, or the repository does not use `develop`, use the printed `git stash` steps. If you took files out of Git, a command that commits this first is printed too |
| `because files on this machine that .gitignore lists would be overwritten` | The commits to take contain a file or folder with the name of a file that this PC ignores | Move the file somewhere else, run again, then put it back. If it should not be committed, remove it on that branch with `git rm --cached` |
| `it could not be checked whether files on this machine` | Git reported an error while the scripts looked for such files | Fix the cause shown by Git |
| `Branches or files changed while the menu was open` | The editor fetched, or another window changed something, while the menu was open | Run it again and check the current state |
| `This clone has only part of the history` · `This clone fetches only some of the branches on origin` | It was cloned with `--depth` or `--single-branch` | Take everything with the printed command |
| `New files may be secrets` · `larger than GitHub accepts` | New files that `git add -A` would add. Nothing is committed yet | Add them to `.gitignore`. If a file is safe to push, commit it by hand and run again |
| `These folders hold another Git repository or work tree` | The repository contains another repository, or a folder opened with `git worktree`, that `.gitignore` does not list. Nothing is committed yet | Add it to `.gitignore` or move it out of the repository. Move a work tree with `git worktree move <folder> <new place>`, or its link breaks |
| `Failed to fetch from origin` · `Push failed` | Network, authentication or a protected branch. With `stop.sh`, your work is committed on this PC | Fix the cause shown by Git |
| `has work that was never pushed` · `has commits that were never pushed (up to` | Commits exist only on this PC and would be left out of the merge | Push them with the `stop.sh` shown on the screen. On `main`, use the printed commands to move them to `develop` (to the `hotfix` when you are finishing one) or to push them as they are |
| `has diverged from origin` · `has commits that this machine does not have` | You committed without taking the work another PC pushed | Combine them with the printed command: `git merge` when the commits on this PC include a merge commit or you took files out of Git (`git rm --cached`), otherwise `git pull --rebase` |
| `was deleted on origin (finished` | The branch was finished or discarded on another PC or on GitHub | If it is finished, clean it up with `reset.sh`. To keep working on it, push it again with the printed `git push -u …` |
| `another work tree uses` · `The folder of the work tree that used` | Another folder opened with `git worktree` is on that branch, or the folder was deleted and Git still has its record | Run the printed command, or run the script again in that folder. If you already deleted the folder, clear its record first with `git worktree prune`; if you moved it, link it again with `git worktree repair <new place>` |
| `The link to a work tree is broken` · `The link to the work tree that uses this branch is broken` | The repository folder was moved, and the work tree cannot find it. It is unknown whether that folder has uncommitted changes | Choose `exit`, run `git worktree repair`, and run the script again |
| `stands in the way of the 'backup/' branches` | Git cannot create `backup/<name>` while a branch named `backup` exists | Rename it with the printed `git branch -m …` |
| `Failed to take the new commits` · `Failed to create` | Uncommitted changes overlap the files to receive | `git stash -u` → run again → `git stash pop`. If you took files out of Git, commit this first with the printed command |
| `The merge failed and was aborted` · `The rebase failed and was aborted` | Usually both sides changed the same place. It was undone and the branches are unchanged | Resolve the conflict in the order shown, then push it with `stop.sh`. After a failed rebase, use `main/merge.sh` |
| `Git left files of an unfinished merge` · `The files below are not as they were at the start` | Git stopped while it was writing files, in a folder it cannot write to or at a filter that fails (Git LFS …), or another window changed them meanwhile. The branches are unchanged | Check the listed files, delete or restore them, and fix the cause in the Git message above. If you leave them and run `main/clear.sh` again, they go into the reset commit |
| `Could not go back to the branch where you started` | After undoing, the switch back was blocked by a file that another window changed or by a folder that Git cannot write to | Fix the cause in the Git message, then use the printed `git switch` |
| `rebasing drops what was edited while merging` | Edits made inside a merge commit do not survive a rebase | Use `main/merge.sh` |
| `Merging back into` | The changes of the `release` or `hotfix` conflict with `develop` (or the open `release`). Nothing was released | On the branch to merge back into, resolve it first with the printed `git merge --no-ff …`, push it, and run again |
| `Push rejected` · `The push was rejected, so` · `stale info` · `fetch first` | `origin` changed after the check, or the branch is protected. `origin` and the local branches are unchanged | Run it again. It shows the new commits too |
| `There are branches that are still open` | A `release` or `hotfix` is being prepared (for a rebase, a `feature` counts too) | Finish it with `finish.sh` or clean it up with `reset.sh` |
| `Merge them there and check the result first` · `Merge them and check the result first` | `develop` (or the `release` or `hotfix`) lacks commits of `main` | Merge, check and push them in the order shown |
| `The version must be higher than the last release` · `A hotfix version must be lower than the open release` · `A release version must be higher than the open hotfix` | The version is already out, or the order is reversed | Enter another version. If the branch exists already, the printed command creates a branch with the new name and deletes the old one. The old one is not deleted if another PC has pushed more commits to it since |
| `A branch is left whose version is not higher than the last release` | It was merged and released on GitHub, or the old branch was left after a rename | Clean it up with the printed `reset.sh` |
| `This machine has a tag that origin does not have` | A script was closed during a release, or you created the tag by hand | `git tag -d v<version>` |
| `This version is already released` · `has no commits to release` | Another PC finished the branch, or it has no new commits | Clean up with `reset.sh` first (the commits stay under `backup/`). If you need commits that were not released, create a new `hotfix` and move them with `git cherry-pick` |
| `share no history` · `Not switched, because local` | `main/clear.sh` reset `main`, and this branch still has the old history | Moving Another PC to the New History |
| `could not be merged, so` | A branch you chose to merge in `main/clear.sh` changes the same lines as `main` or a branch chosen before it. Nothing was pushed, and the branches and files are back as they were at the start, except for the local cleanup | Resolve the conflict on `main` with the printed command and run it again. If there were uncommitted changes, that command commits them first. If the branch need not be merged, run it again and choose `do not merge` |
| `is left over from an interrupted run` | `main/clear.sh` was closed half way, or it is running in another work tree | If it is not running, run the printed command. It depends on how far the run got → When `main/clear.sh` Was Cut Off |
| `Could not tell whether the push went through` | The connection broke during the push, so it is unknown whether `origin` was reset. Nothing was undone, it stopped on `temp_branch`, and all files are in this folder | Run it again once `origin` can be reached. It prints the command that fits what happened |
| `The reset and the push are done` | `origin` was reset, and only this PC could not be moved (an editor or another Git program was using the repository at that moment, for example) | Fix the cause in the Git message, or wait until the other work is done, and run it again. It shows what to do next |
| `something else switched the branch of this folder or committed in it` | While `main/clear.sh` was running, another window or session switched the branch of the same folder or committed in it. To leave that work alone, it stopped without undoing or cleaning up | When that work is done, switch to `temp_branch` with the printed command and run it again. It shows what to do next |
| `or started to use it during the run` | Before `main/clear.sh` could go back, something else moved `main` (a commit, a pull, a reset) or opened it in another work tree. The files of the start would take the new commits back, so it stopped | Run it again. It shows what to do next |
| `Nothing was undone, and it stopped on` · `What was staged could not be restored` | Another window changed the same files while `main/clear.sh` was going back, or Git left half-written files | Put those changes aside with `git stash` and run it again; it prints the command that goes back. Then take them out with `git stash pop`. If Git refuses because they overlap uncommitted changes, commit those first |
| `got new commits during the run` · `has new commits that were not merged` | The reset is done. Another window or session made these commits after you chose `continue` in the last menu, so they are not in the reset and were left alone | Look at them with the printed command. If the new `main` needs them too, move them with `git cherry-pick` |

### If you moved to another PC without running `stop.sh`

Start on PC B with `start.sh` as usual. The work on PC A stays there. Later, run `stop.sh` on PC A **first**; if it stops with
`Not pushed`, combine the two with the printed command and run it again.

## History Reset (`main/clear.sh`)

> ⚠️ Caution: **this changes the history of the remote `main` irreversibly.** It turns the whole work tree and the branches
> you choose to merge into one `chore: initial reset` commit, pushes it with `--force-with-lease`, and moves `develop` to that commit if it
> exists. Untracked files are included; only files in `.gitignore` are left out. Branches that you do not merge and version tags stay as they
> are, so the old history survives there.

It checks itself first and stops when `origin/main` has commits that this PC has not taken. If a merge, the commit or the push fails, your
branches and files go back to how they were (files deleted by the local cleanup do not come back). If something could not be put back, it
says why and what to do next.

### Deciding About the Remaining Branches

After the reset, the branches left besides `main` share no history with the new `main` and cannot be merged as they are. So the script finds
every branch except `backup/` and `temp_branch` (a name that it uses for a moment), on this PC and on `origin`, and shows them one by one.
No branch or commit changes until you choose `continue` in the last menu.

| On the screen | Meaning |
| --- | --- |
| `Uncommitted changes` | Files left uncommitted in the other work tree (`git worktree`) that uses the branch. A merge does not include them. To include them, choose `exit` and commit them in that folder first. If it says `not checked`, repair the broken link first with `git worktree repair` |
| `Commits not pushed to origin` | Commits that exist only on this PC. A merge includes them |
| `Commits that 'main' does not have` | The commits that a merge adds. The list of commits and a `git diff` command that shows the changes come with it |
| `shares no history with 'main' and cannot be merged` | A branch from before an earlier reset. It does not ask, leaves the branch as it is, and shows the command that takes files out of it |
| `is in a branch you chose before, so it is merged along with it` | A branch you chose to `merge` before has all the commits that `main` does not have. It does not ask, and merges and deletes this one too. The list of the last confirmation names it as well |
| `A work tree that is not on a branch has work in it` | Another work tree has commits or uncommitted changes without a branch (detached HEAD). There is no branch to merge, so it does not ask. To include them, choose `exit`, then create a branch and commit in that folder |
| `origin has a branch 'temp_branch'` | An editor published the temporary branch of a run that was cut off. It does not ask and leaves the branch alone. Look at it with the printed command and delete it if you do not need it |

A menu opens for each branch that has commits which `main` does not have.

| Choice | What happens |
| --- | --- |
| `merge` | The branches are merged in the order you chose them and go into the reset commit. Afterwards their commits are kept as `backup/<name>-<sha>` on this PC and the branches (local and origin) are deleted. A branch that another work tree uses is not deleted; the script prints one command that moves it to the new `main` and one that deletes only the branch (the folder stays either way) |
| `do not merge` | It stays as it is. To go on working on it, move it onto the new `main` with the one-line command printed at the end. The branch becomes one commit, and the original commits stay under `backup/`. If moving it would overwrite files that `.gitignore` lists, their names are shown too |
| `exit` | Ends without changing a branch or a commit |

- It does not ask about a branch whose commits are all in `main`. It only prints the command that deletes it at the end.
- `develop` is never deleted. Merged or not, it moves to the reset commit, and commits that `main` did not have are kept under `backup/`. The
  same goes for a `develop` left over from an earlier reset.
- Merging a `release` or `hotfix` here adds no version tag. To release it, choose `exit` and run its `finish.sh` first.
- After the last choice the script lists what happens to each branch, the unpushed commits and the uncommitted changes on `main`, and asks for
  a last confirmation.
- Nobody has tested the merged result yet. Run the checks of the repository before you deploy or publish it.

### Before the reset

1. Push the work of every PC to `origin`. In a repository that does not use `develop`, commit on each PC and push `main`. Otherwise push
   with the `stop.sh` of the current branch. The script shows only the branches on this PC and on `origin`; it cannot know about work that
   another PC never pushed.
2. Back up the history to one bundle file. The output must contain `... is okay` and `The bundle records a complete history.`
   Uncommitted changes and files in `.gitignore` are not included.

   ```bash
   BACKUP=~/$(basename "$(git remote get-url origin)" .git)-$(date +%Y%m%d-%H%M%S).bundle
   git fetch origin && git bundle create "${BACKUP}" --all && git bundle verify "${BACKUP}"
   ```

Even without a bundle, the PC that ran the reset keeps the old history in `git reflog show HEAD` for a while (it is removed when `git gc`
runs after the default 30 days). `utility-git-recovery-skill` has the steps to take it out.

To restore from a bundle, fetch its branches under `refs/backup/`. Use the real file name.

```bash
git fetch ~/<repository>-20261223-091500.bundle '+refs/*:refs/backup/*'
git log --oneline refs/backup/remotes/origin/main
```

### When `main/clear.sh` Was Cut Off

Before it merges, it commits everything to `temp_branch`, even the uncommitted changes. If it is cut off, all your work is on that branch.
Run it again, and it prints the command that fits the state. Run that command, then run the script again.

| State | What the printed command does |
| --- | --- |
| `origin` does not have the reset commit, and `main` is where it was | Puts the files and what was staged back as they were at the start and goes back to `main`. If Git left files of an unfinished merge, they are listed with the command that restores them |
| `origin` does not have the reset commit, and `main` got a commit or a pull since then | Only switches to `main`, because the files of the start would take the new commits back. The `git merge --squash …` that comes next puts the uncommitted changes of the start back in |
| `origin` has the reset commit | Moves this PC to that commit. The files stay as they are. The commands that move or delete the remaining branches come next |
| Another work tree uses `main` | Takes that folder off `main` (`git switch --detach`). The files in it stay as they are |

Commits made after that stay on their branch or under `backup/`.

### Moving Another PC to the New History

Branches that another PC created before the reset share no history with the new `main` and cannot be merged. `stop.sh` commits the work
but does not push it (a push would bring the deleted history back); `start.sh` stops and tells you what to do.

1. If there is uncommitted work, run `stop.sh`. Stopping without a push is expected. In a repository that does not use `develop`, put the
   work aside with `git stash -u` instead.
2. Run `develop/reset.sh`. It keeps the old `develop` and `main` as `backup/develop-<sha>` and `backup/main-<sha>` and moves both to the
   new `main`. When `origin` has no `develop`, it creates none and moves only the branches on this PC. Take the work back with
   `git stash pop`.
3. If there are `feature`, `release` or `hotfix` branches with the old history, clean them up with the `reset.sh` of their folder. They
   are backed up too. Delete branches with other names with `git branch -D <branch>` after looking at them.
4. `git cherry-pick` the commits you want from `backup/…`.

## Reference

- [Git documentation](https://git-scm.com/docs) · [Pro Git — Basic Branching and Merging](https://git-scm.com/book/en/v2/Git-Branching-Basic-Branching-and-Merging)
- [How we use Git-flow](https://techblog.woowahan.com/2553/) (in Korean) · [A successful Git branching model](https://nvie.com/posts/a-successful-git-branching-model/)
