---
paths:
  - "scripts/utility/git/**"
---

# Git-flow Rules

These rules are the source of truth for **which branch a change starts from and when it goes into `main`**.

**Division of labor (no duplication):** `utility-git-branch-rule.md` covers what to follow when creating, merging and deleting branches, and
`utility-git-commit-rule.md` covers commits, their messages and their approval. The reference document holds the steps and the reasons for
each flow, and `scripts/utility/git/ABSTRACT.md` holds how to use the scripts and what to do when one stops. This file repeats none of that.

**Shared text:** several repositories use the same text up to "In this repository", and the same document and skill of this name. This is the
English edition. To change it, follow `scripts/CLAUDE.md` → Git Utilities (English Edition) `[MUST]`.

- `.claude/docs/utility-git-flow-docs.md` — steps of each flow, remaining branches at a reset, moving to Git-flow, reasons
- `.claude/skills/utility-git-flow-skill/SKILL.md` — entry point: read the stage, choose a flow, check, name the script
- `.claude/rules/utility-git-branch-rule.md` — branch names, who runs what, how to merge
- `.claude/rules/utility-git-commit-rule.md` — commits, messages, approval
- `scripts/utility/git/ABSTRACT.md` — script usage and history reset

## The two stages

A repository is in one of the two stages below. Whether `origin` has a `develop` branch decides which one. When the command fails (network,
authentication), empty output says nothing about the stage. Do not write the result into a document — it soon becomes wrong.

```bash
git ls-remote --heads origin develop   # no output: main-only stage. Output: Git-flow stage
```

| | Main-only stage | Git-flow stage |
| --- | --- | --- |
| Where the work happens | `main` | `develop` and the supporting branches |
| What `main` holds | All the work so far | What can be released |
| How changes get into `main` | An approved commit is pushed, or the user turns everything into one commit with `main/clear.sh` | `release`, `hotfix` or the simple path |
| Sections that apply | "In both stages" | All of them |

- `[MUST]` The user moves the repository to the next stage. When the user runs `develop/start.sh`, `develop` is created and Git-flow applies
  from then on. Claude never creates `develop` itself. In the main-only stage, do not suggest `develop/stop.sh` either — it also creates and
  pushes `develop`.
- `[SHOULD]` Suggest the move when one of these is true:
  - Versions start to go out.
  - The history of `main` must not be removed — it is needed as a reference point for a deployment or an edition, or other people clone it.
  - Changes that cannot go out yet have to be kept apart from changes that go out now.

## In both stages

- `[MUST]` The scripts check history, not content. Finish the checks in "In this repository" yourself: before merging into `main` in the
  Git-flow stage, before deploying or publishing in the main-only stage. A check that could not run is not a pass.
- `[MUST]` Deploying and publishing are separate from getting a change into `main`. Ask for approval separately.

### Resetting the history (`main/clear.sh`)

It turns the history of `main` into one commit. The branches left besides `main` then share no history with the new `main` and cannot be
merged as they are.

- `[MUST]` Only the user runs it. Claude does not run it even when it is approved.
- `[MUST]` Reset only after deciding what happens to every remaining branch. For each branch except `backup/`, the script shows the uncommitted
  changes, the commits that were not pushed and the commits that `main` does not have, and asks whether to merge it. Before naming the script,
  Claude checks the same things and reports them (section 1 of the reference document). The user decides what is merged.
- `[MUST]` Finish a `release` or `hotfix` that should go out with a version with `finish.sh` first — a merge during the reset adds no tag.
- `[MUST]` What was merged during a reset is a combination that nobody has checked yet. In both stages, run the checks above after the reset and
  before deploying or publishing.
- `[MUST]` Do not recommend a reset in the Git-flow stage. If the user wants one, say first what is lost: version tags are no longer connected
  to the new `main`, the merge commits that let you undo one feature are gone, and every PC has to move to the new history.
- `[SHOULD]` Before a history made of separate commits is removed, recommend the bundle backup in `ABSTRACT.md` → Before the reset.

## The Git-flow stage

### The five branch types

`main` and `develop` always exist. `feature`, `release` and `hotfix` exist only while they are needed and are deleted when finished.

| Branch | Purpose | Starts from | Merges into |
| --- | --- | --- | --- |
| `main` | The branch that can be released as a product | — | — |
| `develop` | Development of the next release | `main` | `main`, through a `release` (directly on the simple path) |
| `feature/<name>` | Development of one feature | `develop` | `develop` |
| `release/<version>` | Preparation of this release | `develop` | `main` + tag → `develop` |
| `hotfix/<version>` | Fix for a bug in a released version | `main` | `main` + tag → the open `release` (`develop` if there is none) |

### Choosing a flow

| Situation | Flow | When `main` changes |
| --- | --- | --- |
| The work takes days, or something else must go out before it is done | `feature` | It does not (only `develop` does) |
| A version goes out | `release` | `release/finish.sh` |
| A released version has an urgent bug, and `develop` holds changes that cannot go out yet | `hotfix` | `hotfix/finish.sh` |
| A change that is done within a day goes out without a version | Simple path (`develop` → `main`) | `main/merge.sh` |

"In this repository" says which flow is the normal one here.

### Merge directions

- `[MUST]` Never merge in a direction that "The five branch types" does not list: no `feature` straight into `main`, no new features in a
  `release`. The only exception is merging the remaining branches into `main` when the history is reset — afterwards they can no longer be merged.
- `[MUST]` Never commit directly to `main`. `develop/stop.sh` moves changes that were started on `main` to `develop` and saves them there.
- `[MUST]` Every commit on `main` is also on `develop`, so that a fixed bug does not come back in the next release. The only exception is the
  time between merging a `hotfix` into an open `release` and finishing that `release`.

### Versions and tags

- `[MUST]` Versions are written `X.Y.Z`. Only one `release` and one `hotfix` are open at a time. A new version is higher than the last tag, and
  a `hotfix` is lower than the open `release`.
- `[MUST]` `release/finish.sh` and `hotfix/finish.sh` create the tag `v<X.Y.Z>`. Never delete or move a tag that went out. Fix a bad release
  with the next version.
- `[SHOULD]` Follow Semantic Versioning: `X` for a breaking change, `Y` for a new feature, `Z` for bug fixes only.

## In this repository

- Nothing is deployed from here: other Symfony projects copy these scripts, container files and templates. In the Git-flow stage, `main` means
  **templates that can be copied and run**. In the main-only stage it also holds work in progress.
- In the Git-flow stage, normally use the **simple path**: work on `develop`, then `main/merge.sh`. Use a `feature` for work that takes days or
  touches several platform trees (`linux/ubuntu`, `windows/wsl`, `mac/os`).
- Use a `release` when projects that copied an earlier version need to know what changed: the tag `v<version>` gives them a fixed point to
  compare with. A renamed function, path or `.env.app` key that a copy depends on is a breaking change (`X`).
- `[MUST]` Checks: `bash -n` and `shellcheck` on every changed script, and the English-only check in `CLAUDE.md` → Documentation Language.
  For scripts under `tools/`, run `shellcheck --rcfile scripts/.shellcheckrc` — that file does not reach them, and without it ShellCheck reports
  things that this project allows. `.claude/scripts/statusline.sh` comes from another project and is only checked with `bash -n`.
  Nothing checks a push or a pull request — `.github/workflows/` only has the scheduled and manual `composer-audit`. What GitHub Actions is
  for here is in `utility-github-action-rule.md`.
