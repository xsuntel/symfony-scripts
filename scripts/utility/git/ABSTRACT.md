# Scripts - Console Commands

## Git - Config

### Global

* Update default branch

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"

git config --global init.defaultBranch main
git config --global credential.helper store

git config --global --list
```

### Local

* Update Configuration

```bash
git config --local core.editor vi
git config --local core.autocrlf input   # Linux · macOS — WSL2 is true (see ./_config.sh)
git config --local color.ui true
git config --local diff.ui auto
git config --local format.pretty oneline
git config --local pull.rebase true
git config --local push.default simple

git config --local --list
```

* Reset password

```bash
git config --local --unset credential.helper
```

* Store credentials for this repository only

```bash
git config --local credential.helper store
```

#### Branch

* Move

```bash
git branch
git switch {branch_name}
```

* Rename

```bash
git branch
git branch -m {old_branch_name} {new_branch_name}
```

* Delete

```bash
git branch
git branch -d {branch_name}
```

## Project Standard Operating Process (Daily Workflow)

* The rule is **"`start.sh` before you start working, `stop.sh` when you finish"**. Work always happens on the
  `develop` branch; the default branch (`main`) only changes when `start.sh` merges the previous day's `develop`.

① Start of work (on any PC)

  `start.sh` — merges `origin/develop` into `main` and pushes it, deletes the processed `develop`, and creates a new
  `develop` from `main`. If there are uncommitted changes or unpushed local `develop` commits, it stops without
  changing anything.

② End of work

  `stop.sh` — creates a WIP commit on `develop` (`chore: save work in progress from <host> (<date>)`) and pushes it to
  `origin/develop`. It never force-pushes, so the push is rejected if another PC pushed first → run
  `git pull --rebase origin develop`, then run it again.

### "Oops, I forgot to push" — recovery

* If you run `start.sh` on PC B without having run `stop.sh` on PC A, PC A's work is not lost.
  When you later run `start.sh` on PC A, it detects the "unpushed local `develop`" and stops.
  Then run `git checkout develop && stop.sh` → `git pull --rebase origin develop` if needed → `start.sh`.

## Tools

| Script | Target branch | What it does |
| --- | --- | --- |
| `./scripts/utility/git/branch/develop/start.sh` | `develop` → `main` | Merges the previous `develop` into `main`, pushes, and creates a new `develop` |
| `./scripts/utility/git/branch/develop/stop.sh` | `develop` | WIP commit + fast-forward push |
| `./scripts/utility/git/branch/develop/reset.sh` | `develop` | Cleans local artifacts and deletes a `develop` (local and remote) that is already merged into `main` — **it does not change `main` history** |
| `./scripts/utility/git/branch/main/clear.sh` | `main` | Cleans local artifacts, rebuilds `main` history as a single commit (`chore: initial reset`), pushes it with `--force-with-lease`, then deletes `develop` (local and remote) |
| `./scripts/utility/git/branch/main/merge.sh` | `origin/develop` → `main` | Integrates `origin/develop` into `main` as a **`--no-ff` merge commit** (`chore: merge develop into main`) and pushes `main` normally. `develop` is kept |
| `./scripts/utility/git/branch/main/rebase.sh` | `origin/develop` → `main` | Rebases `develop` onto `origin/main`, fast-forwards `main`, then pushes **both branches in one `--atomic` push** (`develop` with `--force-with-lease`). `main` history stays linear |

`start.sh` vs. `main/{merge,rebase}.sh` — `start.sh` is the **daily routine** (merge, then delete and recreate
`develop`); the two `main/` scripts **integrate into `main` only and keep `develop`**. All of them check the following
before starting and stop on any hit: uncommitted changes · a git operation in progress · no `origin/develop` ·
commits that exist only on local `main`/`develop` · no common history with `main` (after `main/clear.sh`). If there
is nothing to integrate, they finish without changing anything.

> ⚠️ Caution: `rebase.sh` rewrites `develop` commits (unchanged if they are already on top of `main`). After running
> it, every **other PC** must realign its local `develop` with
> `git fetch origin && git switch develop && git reset --hard origin/develop` — otherwise that PC's `stop.sh` push is
> rejected and `start.sh` stops on "unpushed commits".
> On a conflict, both scripts abort the merge/rebase, leave the branches as they were, and print the manual
> resolution commands.

> ⚠️ Caution: `main/clear.sh` overwrites remote history. Its order is
> **preflight → confirmation menu → `_project.sh` cleanup → orphan commit (`git add -A`) → lease push → delete
> `develop`**, and it stops **before** any cleanup or history change when:
>
> - a branch other than `main` has uncommitted changes → save them with `develop/stop.sh`
> - a merge, rebase, cherry-pick, etc. is in progress (checked even when already on `main`)
> - `temp_branch` already exists · `origin/main` has commits that are not local
> - `develop` shares history with `main` and has unmerged commits → merge them with `develop/start.sh`
>
> An **unrelated** `develop` left by a previous reset is backed up from the menu to a local
> `backup/develop-<short-sha>` branch, then deleted.
> Machine cleanup (deleting `/etc/sudoers.d/${USER}`, emptying the Trash) runs in `setPlatform`, **before** the
> preflight, and only in `main/clear.sh`.

> ⚠️ Caution: `develop/reset.sh` does **not** share that ordering. Its `setPlatform` only prints a header, and its
> `setProject` sources the destructive `_project.sh` **before** the preflight checks and before the
> `continue`/`exit` confirmation menu — the local artifacts are cleaned even if you then choose `exit`.

## Reference

* Git            - [Documents](https://git-scm.com/)
