---
paths:
  - ".github/**"
---

# GitHub Actions Rules

These rules are the source of truth for **what GitHub Actions does in this repository and how a workflow is written, changed and read**.

**Division of labor (no duplication):** `utility-git-flow-rule.md` says which branch a change goes to and which checks come before `main`, and
`utility-git-commit-rule.md` covers the commit (type `ci`, no scope). What runs today, the gaps found, the proposed workflows and the reasons are
in the reference document. This file repeats none of that.

**This repository only:** unlike the `utility-git-*` files, these three have no canonical copy in `~/.claude`. Change them here.

- `.claude/docs/utility-github-action-docs.md` — current state, gaps, proposed workflows, operation, GitHub settings, lockfile, sources
- `.claude/skills/utility-github-action-skill/SKILL.md` — entry point: status, new or changed workflow, failed run, action update
- `.claude/rules/utility-git-flow-rule.md` — the checks before `main`
- `.claude/rules/utility-git-commit-rule.md` — commits, messages, approval

## What Actions is for here

- `[MUST]` Workflows **check**; they never deploy. Every `deploy.sh` under `scripts/deploy/prod/` and `scripts/containers/` waits for an answer
  to a `select` menu, and `app/` holds no application. A deploy workflow belongs to the project that copies these templates. Adding one here is
  a user decision.
- `[MUST]` A result is information, not a gate. The branch scripts merge on the PC and push `main` and `develop` directly, so a run starts after
  the change has arrived. The local checks in `utility-git-flow-rule.md` → In this repository stay the gate, also when a workflow does the same.
- `[MUST]` Do not recommend required status checks or a required pull request for `main` or `develop` while the branch scripts push to them
  (section 6 of the reference document).
- `[MUST]` A check that found nothing to check is not a pass. Say "nothing was checked" when a run is green for that reason — `composer-audit`
  is, as long as there is no `app/composer.json`.

## Events

| Event | Use | Condition |
| --- | --- | --- |
| `push` | Check what the scripts pushed | Name the branches: `main`, `develop`, `feature/**`, `release/**`, `hotfix/**` |
| `pull_request` | Check a `feature` under review, a fork or Dependabot | No secrets, read-only token |
| `schedule` | Checks whose result changes without a commit (security advisories) | Not at minute 0. Runs only from the default branch |
| `workflow_dispatch` | Run by hand | Add it to every scheduled workflow |

- `[MUST]` Do not use `pull_request_target`, `workflow_run` or `issue_comment`. They run with the rights of this repository on input that others
  control. If one seems necessary, stop and ask the user.
- `[SHOULD]` Give a workflow that runs on `push` or `pull_request` a `concurrency` group with `cancel-in-progress: true`. Never cancel a running
  deployment that way in a project that has one.

## Runner and shell

- `[MUST]` Use GitHub-hosted runners only. The repository may be public, and there anybody who opens a pull request could run code on a
  self-hosted machine.
- `[MUST]` Name the version of the image (`ubuntu-26.04`), not `ubuntu-latest`. That label moves to another release, and the tools change with it.
  Take an image whose ShellCheck and PHP match the baselines in `scripts/CLAUDE.md`.
- `[MUST]` Set `timeout-minutes` on every job. The default is 360.
- `[MUST]` Set `defaults.run.shell: bash`. Only the named shell turns on `pipefail`; without it, a failure on the left side of a pipe is lost.
- `[MUST]` A check fails when the check itself could not run. Tell "found nothing" from "the command failed" by the exit code.

## Permissions, secrets and input

- `[MUST]` Every workflow has a top-level `permissions` key with `contents: read`. Raise a single job, never the workflow, and say why in a comment.
- `[MUST]` No secret is needed for the checks here. When one is, the user creates it on GitHub; Claude names it but never asks for, prints or
  writes its value.
- `[MUST]` Never store a long-lived cloud key as a secret. Use OpenID Connect.
- `[MUST]` Do not print or upload files that `CLAUDE.md` → Read-denied files lists. Logs and artifacts of a public repository can be read by
  others, and `scripts/containers/prod/.env.prod.local` is tracked, so a runner has it.
- `[MUST]` Never put `${{ }}` with a value that others control (branch name, title, message) into `run`. Pass it through `env` and quote the
  shell variable.
- `[SHOULD]` Set `persist-credentials: false` on `actions/checkout` in a job that does not push.

## Actions of others

- `[SHOULD]` Use what the runner image already has before adding an action. An action that is not there cannot be taken over.
- `[MUST]` Pin every action to the full commit SHA with the version behind it: `uses: actions/checkout@<40 characters> # v7.0.1`. Take the SHA from
  the repository of the action itself (`git ls-remote`), never from an article or from memory.
- `[MUST]` Read what changed between the two versions before updating a pin. Do not take a release on the day it appears.
- `[SHOULD]` Move to a lockfile (`.github/workflows/actions.lock`) when `gh` is installed (section 7 of the reference document). From then on
  `gh actions-lock` writes it; never edit it by hand.
- `[CONSIDER]` Put steps into a local action under `.github/actions/` when a second workflow needs the same ones, not before.

## Files

- `[MUST]` GitHub reads only `*.yml` and `*.yaml` directly under `.github/workflows/`, and `.github/dependabot.yml`. `ci.bak` and `dependabot.bak`
  are parked: never describe them as running.
- `[MUST]` Do not activate a parked file by renaming it. Correct it first against section 2 of the reference document.
- `[MUST]` Names, comments and messages in a workflow are English (`CLAUDE.md` → Response Constraints).

## Changing and approval

- `[MUST]` Show the change and its effect first: which event starts it, on which branch, with which permissions. A workflow takes effect with the
  push, not with the edit, so approval to edit is not approval to commit or push.
- `[MUST]` Check it before the commit: `actionlint` without findings, and the commands of each `run` executed locally — once on the real tree and
  once on a copy with an error planted in it. A check that has never failed proves nothing.
- `[MUST]` The user changes settings on GitHub (Actions permissions, policies, rulesets, environments, secrets). Claude names the page and the
  value.
- `[MUST]` When a workflow is added, removed or renamed, update the places that describe it in the same change: `CLAUDE.md` (Dependency Security,
  Known deviations), `utility-git-flow-rule.md` → In this repository, `.github/PULL_REQUEST_TEMPLATE.md` and section 1 of the reference document.
- Actions versions, runner images, prices and defaults change without notice. Look them up in the sources of the reference document before
  relying on them, and write down the date.
