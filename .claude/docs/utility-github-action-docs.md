# GitHub Actions Operating Guide — State, Gaps and Design

What runs in this repository, where that differs from what the documents and GitHub say, and how CI/CD is meant to work here. The rules are the
source of truth; if the two disagree, follow the rules.

Measured on 2026-12-24, in the repository and in the sources of section 8. Measure again before relying on a value.

- `.claude/rules/utility-github-action-rule.md` — events, runner, permissions, pinning, approval (source of truth)
- `.claude/skills/utility-github-action-skill/SKILL.md` — entry point for status, changes and failed runs
- `.claude/docs/utility-git-branch-docs.md` — pull requests, and what branch protection blocks (sections 3 and 8)

---

## 1. What runs today

| File | Runs? | What it does |
| --- | --- | --- |
| `.github/workflows/composer-audit.yaml` | Yes — Monday 12:00 UTC (21:00 in Seoul) and by hand | Looks for `app/composer.json`. There is none, so it ends with a notice and **audits nothing** |
| `.github/workflows/ci.bak` | No — GitHub does not read the extension | Parked pipeline for the application: PHP-CS-Fixer, PHPStan, PHPUnit, `composer audit` |
| `.github/dependabot.bak` | No — not named `dependabot.yml` | Parked update configuration for Composer, npm and the actions |
| `.github/actions/` | — | Only `.gitkeep` |
| `.github/PULL_REQUEST_TEMPLATE.md` | Shown in a new pull request | Lists the checks to run by hand and says that no workflow enforces them |

**Not checked:** the settings and the run history on GitHub. `gh` is not installed on the machine where this was measured, and it is not known
whether the repository is public or private. The rules therefore assume the stricter case, public.

## 2. Gaps and contradictions

None of the corrections to `.github/` has been made: on 2026-12-24 the user chose to change the documents only. "Proposal" points to the corrected
file in section 4.

| # | What it looks like | What is true | Correction |
| --- | --- | --- | --- |
| 1 | The repository has CI | What it ships, more than 100 shell scripts, is checked by no workflow. The scripts are clean, but only because they are checked by hand | Proposal 4.1 |
| 2 | A green `composer-audit` means safe dependencies | Nothing is audited while `app/` is empty. With an application, `app/composer.lock` is gitignored, so the run resolves the versions of that day and not those that are deployed | Proposal 4.2 warns about it. A project with an application commits its `composer.lock` |
| 3 | `actions/checkout@v6` and `shivammathur/setup-php@v2` are versions | They are tags that can be moved. GitHub recommends a lockfile or a full commit SHA. `checkout` is at v7.0.1 | Proposal 4.2 pins the SHA and needs no `setup-php` |
| 4 | `ubuntu-latest` is one system | It moved to 26.04 in November 2026. GitHub's runner reference still said 24.04, the `runner-images` repository said 26.04. ShellCheck is 0.9.0 on 24.04 and 0.11.0 on 26.04 (our baseline); PHP is 8.3.6 and 8.5.4 | Name `ubuntu-26.04` |
| 5 | The schedule is safe | It starts on the hour, when GitHub delays or drops runs. No `timeout-minutes`, so a job that hangs runs for 360 minutes. In a public repository a schedule is switched off after 60 days without activity | Proposal 4.2; monthly check in section 5 |
| 6 | `ci.bak` only has to be renamed | PHP 8.4 instead of 8.5, `checkout@v4`, no timeout, no check of the shell scripts. All four jobs install with Composer in `app/`, which has no `composer.json`, so they fail. `composer audit` would run twice | Rewrite it when `app/` exists (section 4.4) |
| 7 | `dependabot.bak` only has to be renamed | `/app` has no `composer.json` and no `package.json`. `prefix: chore` with `include: scope` writes `chore(deps): …`, but the commit rules ask for `ci: …` | Proposal 4.3 |
| 8 | A deploy job is the next step | All nine `deploy.sh` files under `scripts/deploy/prod/` and `scripts/containers/` wait for a menu answer. On a runner there is nobody to give it | No deployment here (section 3) |
| 9 | Required checks would protect `main` | They have to pass before a commit reaches the branch. The scripts push merge commits that no check has seen, so the push would be rejected `[Inferred]` | Results are information (section 6) |
| 10 | "`shellcheck` on every changed script" works everywhere | `tools/**` lies outside `scripts/.shellcheckrc` and shows four findings that the project allows. With `--rcfile scripts/.shellcheckrc` there are none | Corrected in `utility-git-flow-rule.md` |

`[Verified]` for 1–8 and 10 [Bash: `git ls-files .github`, `git ls-files '*.sh'`, `grep -L select` over the deploy scripts, `shellcheck` with and
without `--rcfile`, `git ls-remote --tags`, `runner-images` README files], and the sources in section 8.

## 3. Design for this repository

The target. Of the right-hand side, only the weekly run exists today, and it has nothing to audit (section 1).

```text
          on the PC (the gate)                                GitHub Actions (information)
 edit ─▶ bash -n · shellcheck · English only ─▶ commit ─▶ push ─▶ the same checks on a clean machine ─▶ Actions tab, notification
                                                                    every week: security advisories ─▶ warning
 deployment: not from here. A project copies the scripts and deploys from its own repository
```

| Decision | Reason | Price |
| --- | --- | --- |
| Check, do not deploy | The deliverable is a set of templates. Deploy scripts need a person at a terminal, and there is no application to deploy | A mistake in a deploy script shows only in the project that uses it |
| Information instead of a gate | One person works from several PCs, and the scripts push merges directly. A gate would stop `finish.sh` and `main/clear.sh` | A broken commit can reach `main`. The next commit has to fix it |
| The same commands locally and on the runner | A result that differs then points to the machine — a missing file, another version — and not to the check | Both places change together |
| Tools of the image instead of actions | ShellCheck, PHP 8.5 and Composer are on `ubuntu-26.04`. One action (`checkout`) is left to watch | The versions change when GitHub updates the image. The ShellCheck step prints its version for that reason |
| Pinned SHA now, lockfile later | A SHA needs no extra tool. The lockfile also covers what actions pull in themselves, but it needs `gh` | Pins grow old, so Dependabot or the monthly check updates them |

On the three axes: more platforms or scripts only make the ShellCheck step longer (**scalability**, about 17 seconds on 4 processes today);
one workflow with one job is cheap to change (**maintainability**); a run delays nobody, because nothing waits for it (**performance**).
Alternative: pull requests with required checks. Choose it when several people change the repository — the branch scripts then no longer fit
as they are.

### Which event in which stage

This applies once proposal 4.1 is in place. Until then no push starts a run, and the local checks are all there is.

| Stage (`utility-git-flow-rule.md`) | What starts a run | When to look at it |
| --- | --- | --- |
| Main-only | The push to `main`, also the one of `main/clear.sh` | After the push, before another project copies the templates |
| Git-flow, `feature` | `feature/stop.sh`, or the pull request | Before `feature/finish.sh` |
| Git-flow, `release` or `hotfix` | `release/stop.sh`, `hotfix/stop.sh` | **Before `finish.sh`** — it creates the tag, and a tag that went out is never moved |
| Git-flow, simple path | `develop/stop.sh` | Before `main/merge.sh` |

A branch with an open pull request runs twice: once as it is and once merged into its base. That is intended.

## 4. Proposed workflows (not applied)

Checked on 2026-12-24/25: the YAML parses, and `actionlint` 1.7.12 reports only that it does not know the label `ubuntu-26.04` yet. Every `run` of
4.1 passed on a clean clone and failed on clones with a planted syntax error, a ShellCheck finding in `scripts/` and in `tools/`, and Korean
text. The `run` steps of 4.2 were executed with an empty `app/` and with a small `composer.json`. None of them has run on GitHub yet.

### 4.1 `.github/workflows/ci.yaml` (new)

```yaml
name: CI

on:
    push:
        branches: [main, develop, 'feature/**', 'release/**', 'hotfix/**']
    pull_request:
    workflow_dispatch:

permissions:
    contents: read

# A newer push makes the older run pointless
concurrency:
    group: ${{ github.workflow }}-${{ github.ref }}
    cancel-in-progress: true

# Naming bash turns on pipefail; without a name GitHub runs `bash -e` only
defaults:
    run:
        shell: bash

jobs:
    scripts:
        name: Shell scripts and documentation language
        # Named version: this image has ShellCheck 0.11.0, the version of the baseline in scripts/CLAUDE.md
        runs-on: ubuntu-26.04
        timeout-minutes: 10
        env:
            # The Hangul range in the last step needs a UTF-8 locale
            LC_ALL: C.UTF-8

        steps:
            - name: Check out the repository
              uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - name: Syntax (bash -n)
              run: git ls-files -z '*.sh' | xargs -0 -n 1 bash -n

            # tools/ is outside the reach of scripts/.shellcheckrc, so the file is named here
            - name: ShellCheck
              if: ${{ !cancelled() }}
              run: |
                  shellcheck --version
                  git ls-files -z 'scripts/*.sh' 'tools/*.sh' \
                      | xargs -0 -n 10 -P 4 shellcheck --rcfile scripts/.shellcheckrc

            # git grep: 0 = found, 1 = nothing found, anything else = the check itself failed
            - name: English only
              if: ${{ !cancelled() }}
              run: |
                  rc=0
                  git grep -nP '[\x{AC00}-\x{D7A3}]' -- '*.md' '*.sh' '*.yaml' '*.yml' || rc=$?
                  if [[ "${rc}" -ne 1 ]]; then
                      echo "::error::Korean text found, or git grep failed (exit code ${rc})"
                      exit 1
                  fi
```

### 4.2 `.github/workflows/composer-audit.yaml` (replaces the current one)

```yaml
name: Composer Security Audit

on:
    schedule:
        # Not on the hour: GitHub delays or drops scheduled runs when load is high
        - cron: '17 9 * * 1'
          timezone: Asia/Seoul
    workflow_dispatch:

permissions:
    contents: read

# The Symfony application lives in app/ (see CLAUDE.md), not at the repository root
defaults:
    run:
        shell: bash
        working-directory: app

jobs:
    composer-audit:
        # Named version: this image has PHP 8.5 and Composer, so no setup action is needed
        runs-on: ubuntu-26.04
        timeout-minutes: 10

        steps:
            - name: Check out the repository
              uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            # This wrapper repository may not contain the Symfony app yet - skip instead of failing
            - name: Detect Composer files
              id: detect
              run: |
                  if [[ -f composer.json ]]; then
                      echo "has_manifest=true" >> "${GITHUB_OUTPUT}"
                  else
                      echo "has_manifest=false" >> "${GITHUB_OUTPUT}"
                      echo "::warning::app/composer.json not found - NOTHING WAS AUDITED"
                  fi
                  if [[ -f composer.lock ]]; then
                      echo "has_lock=true" >> "${GITHUB_OUTPUT}"
                  else
                      echo "has_lock=false" >> "${GITHUB_OUTPUT}"
                  fi

            # app/composer.lock is gitignored, so resolve one without installing or running package code.
            # Missing extensions do not matter here, because nothing is installed
            - name: Resolve composer.lock
              if: steps.detect.outputs.has_manifest == 'true' && steps.detect.outputs.has_lock == 'false'
              run: composer update --no-install --no-scripts --no-plugins --no-progress --ignore-platform-req='ext-*'

            - name: Run Composer audit
              if: steps.detect.outputs.has_manifest == 'true'
              run: composer audit --locked --format=plain
```

The commented-out Slack step of the current file is gone: GitHub notifies about failed runs itself (section 5), and one secret less is better.

### 4.3 `.github/dependabot.yml` (new)

```yaml
version: 2
updates:
    # Only the actions in .github/workflows/. Add composer and npm for /app once app/composer.json and app/package.json exist
    - package-ecosystem: github-actions
      directory: /
      schedule:
          interval: weekly
          day: monday
          time: '09:30'
          timezone: Asia/Seoul
      # Wait before taking a new release; a hijacked one is usually noticed within days
      cooldown:
          default-days: 7
      groups:
          actions:
              patterns: ['*']
      # Commit rule: changes to workflows have the type ci and no scope
      commit-message:
          prefix: ci
```

Before you add it:

- Dependabot opens its pull requests against the default branch. In the main-only stage that is right. In the Git-flow stage add
  `target-branch: develop`, because nothing goes into `main` directly.
- Merge with "Create a merge commit", then take it on the PC with `git pull --ff-only`.
- Merge or close its pull requests **before** `main/clear.sh`. The script finds `dependabot/…` branches on `origin` too and asks about each one,
  and afterwards they share no history with the new `main`.
- Its commit messages carry a Markdown body and a `Signed-off-by` trailer. Add them in `utility-git-commit-rule.md` → In this repository to the
  commits that are not judged.

### 4.4 When there is an application

This applies once `app/composer.json` exists here, and to every project that copies these templates.

**CI.** Rewrite `ci.bak` instead of renaming it:

- PHP 8.5 from the image or, when an extension such as `amqp` or `redis` is missing there, a pinned `setup-php`. Compare the version with `PHP_VERSION` in
  `.env.app` (the user reads it) and `config.platform.php`.
- Commit `app/composer.lock`. Without it, `composer install` resolves new versions on every run, and a red run may have nothing to do with the
  change.
- Take PostgreSQL, Redis and RabbitMQ as `services` in the versions of `scripts/containers/dev/docker-compose.env`. A job that runs directly on the
  runner reaches them through `localhost` and mapped ports. Add them when the first integration test needs them.
- One job installs and tests; style, PHPStan and tests are steps, not four jobs that install everything four times.
- `composer audit` stays in its own scheduled workflow: an advisory appears without a commit.

**CD.** Only in the project that owns the application:

| Step | Requirement |
| --- | --- |
| Entry point | A script without a menu. `scripts/deploy/prod/gcp/cloud_run/deploy.sh` waits for a choice; do not pipe an answer into it |
| Login | OpenID Connect: `id-token: write` on the deploy job only, `google-github-actions/auth` pinned to its SHA, and an attribute condition on the provider that names the repository. No service account key |
| Approval | A GitHub environment with required reviewers and a rule for the branch or tag. On the Free plan environments exist only in public repositories |
| Start | The tag `v<X.Y.Z>` that `release/finish.sh` pushes, or `workflow_dispatch` — not every push to `main` |
| Order | A `concurrency` group for each environment with `cancel-in-progress: false`, so that a deployment is never cut off |
| Way back | The previous image tag stays in the registry. Migrations have to work with the old and the new code |

GCP Cloud Run is the default target. Bare-metal targets (office server, VPS) would need a runner or an SSH key with access to the machine; keep
deploying those by hand.

## 5. Operation

### After a push

Look at the Actions tab. GitHub also notifies the user who started the run, by e-mail or on the web, when their account settings have it switched on
for GitHub Actions; "only for failed runs" is enough. For a schedule, that is the user who created the workflow or last changed its `cron` line.
With `gh` installed:

```bash
gh run list --limit 10
gh run view <run id> --log-failed
```

### When a run failed

| What the log shows | Cause | What to do |
| --- | --- | --- |
| A finding in a script | The local check was left out, or run on fewer files | Fix the cause in a new commit. Never disable a rule to get a green run |
| Green on the PC, red on the runner | Another version, a file that is not committed, another locale | Compare the ShellCheck version in the log with `shellcheck --version`, then look at `git status` |
| `composer audit` names an advisory | A dependency has a known hole | Update the dependency. If no fixed version exists, tell the user the risk and let them decide |
| The job did not start, or was cut off | A policy, the budget, the time limit, or an outage at GitHub | Look at the message on the run page and at <https://www.githubstatus.com> |
| An action could not be found | The SHA is wrong or was deleted | Look the version up again with `git ls-remote` |

Run a job again only when the cause lies outside the repository. A check that is red at random gets repaired or removed — nobody reads a check that
is always red.

### Once a month (or before a release)

1. Did the schedule run? In a public repository it stops after 60 days without activity; the user switches it on again in the Actions tab.
2. Are the pins old? Compare them with the newest tags. Without Dependabot, this is the only place where it shows.

   ```bash
   git grep -nE 'uses: ' -- .github/workflows
   git ls-remote --tags --refs --sort=-v:refname https://github.com/actions/checkout.git 'v*' | head -5
   ```

   For an annotated tag, the commit is on the line that ends in `^{}` — leave out `--refs` to see it.
3. Does the image still fit? Compare its ShellCheck and PHP with `scripts/CLAUDE.md`.
4. Are the documents still right? Section 1, and the places that the rules list under Changing and approval.

## 6. Settings on GitHub (user)

Repository → Settings → Actions → General, unless noted. The current values are unknown (section 1).

| Setting | Value | Reason |
| --- | --- | --- |
| Actions permissions | Selected actions: allow actions created by GitHub, block the rest | Only `actions/*` is needed. The current `composer-audit` uses `shivammathur/setup-php` — allow it until 4.2 is applied |
| Require actions to be pinned to a full-length commit SHA | On, after 4.2 is applied | Before that, the current workflow would stop |
| Workflow permissions | Read repository contents | The `permissions` key can lower rights that a careless workflow would otherwise get |
| Allow GitHub Actions to create and approve pull requests | Off | No workflow does so |
| Approval for running fork pull request workflows | All external contributors | Public repositories only |
| Artifact and log retention | 30 days | Nothing here has to be kept longer |
| Policies: `pull_request_target` | Leave the default (blocked) | Since 2026-12-02 public repositories block it |
| Rulesets for `main` and `develop` | No required checks, no required pull request, no block on force pushes | They stop the branch scripts (branch document, section 8) |

| | Public | Private |
| --- | --- | --- |
| Cost of the standard runners | Free | Counts against the monthly allowance of the plan (Free: 12 USD of compute, 500 MB of storage) |
| Schedule after 60 days without activity | Switched off | Not affected, as far as the documentation says |
| Pull requests from forks | Anybody. Read-only token, no secrets | Only when enabled for forks |
| `pull_request_target` | Blocked by default | Not blocked — the rule against it still applies |
| Environments (projects with a deployment) | Every plan | Pro or Team and above |
| Logs and artifacts | Others can read them | Only people with access |

**Before making the repository public**, look for secrets in the whole history and untrack `scripts/containers/prod/.env.prod.local`
(`CLAUDE.md` → Security Guidelines). Both are steps for the user.

## 7. Moving to a lockfile

GitHub recommends the lockfile over SHA pinning since it became generally available on 2026-10-28: it also fixes the actions that other actions
use, and a run stops when an entry is missing. The tool is still below version 1.0 (v0.5.1).

1. The user installs `gh`, logs in and runs `gh extension install github/gh-actions-lock`.
2. Enable Dependabot for the actions first (4.3). It updates the lockfile in the same pull request.
3. Run `gh actions-lock` in the repository root and read the whole diff. It writes `.github/workflows/actions.lock` and also rewrites the `uses:` lines
   to exact versions.
4. Check with `gh actions-lock --verify`, commit, and look at the next run.
5. Then change the pinning rule in `utility-github-action-rule.md`: the lockfile replaces the SHA in the workflow file.

Read a changed `commit` like any version update. When `owner_id` or `repo_id` changed, stop: the name may now belong to another repository.
A reusable workflow of another repository is not covered and still needs a full SHA.

## 8. Sources

Read on 2026-12-24. The Korean pages are translations of the English ones.

| Source | What this guide takes |
| --- | --- |
| [Quickstart](https://docs.github.com/ko/actions/get-started/quickstart), [Tutorials](https://docs.github.com/ko/actions/tutorials), [Overview](https://docs.github.com/ko/actions) | Location and extension of workflow files; the map of the documentation |
| [Workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) | `permissions` sets everything unnamed to `none`, `bash` with `pipefail`, `timeout-minutes` of 360, `concurrency`, `services` |
| [Events that trigger workflows](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows) | Schedule: default branch only, `timezone`, delays on the hour, 60 days. Rights of forks and Dependabot |
| [Secure use](https://docs.github.com/en/actions/reference/security/secure-use) | Least privilege, script injection, pinning, no self-hosted runners in public repositories, OpenID Connect |
| [Workflow dependency lockfiles](https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles), [how to lock](https://docs.github.com/en/actions/how-tos/secure-your-work/lock-workflow-dependencies), [how to enforce](https://docs.github.com/en/actions/how-tos/administer/enforce-workflow-lockfiles) | Section 7 |
| [`pull_request_target` blocked by default](https://blog.github.com/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2/) | Public repositories, since 2026-12-02 |
| [GitHub-hosted runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [`runner-images`](https://github.com/actions/runner-images), [announcement 14748](https://github.com/actions/runner-images/issues/14748) | Image versions and tools. The first two disagreed about `ubuntu-latest` |
| [Settings of a repository](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository), [protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches), [environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) | Section 6. The page on protected branches does not say outright what happens to a direct push of unchecked commits, hence `[Inferred]` in section 2 |
| [Included usage](https://docs.github.com/en/billing/reference/product-usage-included), [billing](https://docs.github.com/en/actions/concepts/billing-and-usage) | Free for public repositories; allowance in USD for private ones |
| [Notifications](https://docs.github.com/en/actions/concepts/workflows-and-actions/notifications-for-workflow-runs) | Who is told about a run |
| [Dependabot options](https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference) | `cooldown`, `groups`, `commit-message`, `target-branch`, `timezone` |
| [OpenID Connect with Google Cloud](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-google-cloud-platform) | Section 4.4 |
