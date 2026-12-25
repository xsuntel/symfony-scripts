---
name: utility-github-action-skill
description: "Operates GitHub Actions in this repository: says what runs and what a result means, writes or changes a workflow and tests it locally, finds the cause of a failed run, updates pinned actions, and prepares the parked files (ci.bak, dependabot.bak). Use for requests such as 'add a workflow', 'set up CI', 'why did the run fail', 'is CI green', 'update the actions', 'enable Dependabot', 'activate ci.bak', 'composer audit workflow', 'actions lockfile' or 'deploy from GitHub Actions', in any language. For commits use utility-git-commit-skill, for branches and pull requests utility-git-branch-skill, for getting a change into main utility-git-flow-skill."
---

# GitHub Actions Skill

Say what GitHub Actions does here, change it safely and explain its results. Workflows in this repository **check and never deploy**, and the local
checks stay the gate. This skill does not commit, push or change settings on GitHub.

- `.claude/rules/utility-github-action-rule.md` — events, runner, permissions, pinning, approval (source of truth)
- `.claude/docs/utility-github-action-docs.md` — current state, gaps, proposed workflows, operation, settings, lockfile, sources
- `.claude/skills/utility-git-commit-skill/SKILL.md` — committing the change

---

## Workflow

1. **Read the rules**, all of them. Read the section of the reference document that step 3 names.

2. **Read the state.** Documents go stale; the files decide.

   ```bash
   git status --short --branch
   git ls-files .github                                  # only *.yml and *.yaml under workflows/ run
   git grep -nE 'uses: |runs-on: |cron: ' -- .github/workflows
   git ls-remote --heads origin develop                  # output means Git-flow stage
   ls app/composer.json app/composer.lock                # without them, composer-audit checks nothing
   command -v gh actionlint docker                       # what is available on this machine
   ```

3. **Choose the task.**

   | Request | What to do | Reference document |
   | --- | --- | --- |
   | What runs, is it green, what does it mean | Answer from step 2. For results on GitHub: `gh run list`, or ask the user to open the Actions tab. Say so when a green run checked nothing | Sections 1 and 5 |
   | Add or change a workflow | Look first whether section 4 already has it. Continue with step 4 | Sections 3 and 4 |
   | A run failed | Read the log: `gh run view <run id> --log-failed`, or ask the user to paste the failed step. Run the same command locally, fix the cause, not the check | Section 5 |
   | Update an action | Find the newest version and its commit, read what changed, replace SHA **and** comment. Continue with step 5 | Section 5 |
   | Activate `ci.bak` or `dependabot.bak` | Do not rename it. Go through its gaps, then continue with step 4. Without `app/composer.json`, the pipeline of `ci.bak` has nothing to run on | Sections 2 and 4 |
   | Move to the lockfile | Needs `gh`, which the user installs and logs in | Section 7 |
   | Deploy from Actions | Not in this repository. Say why, and what the project that owns the application needs | Section 4.4 |
   | A setting on GitHub | Name the page, the value and the reason. The user changes it | Section 6 |

4. **Plan and get approval.** Show briefly:
   - the event and the branches that start it, and what it checks
   - its permissions, secrets (normally none) and actions
   - what else changes with it — the places that the rules list under Changing and approval

   Check every version, SHA and image against its source first. When something cannot be looked up, say so instead of writing it from memory.

5. **Edit and test.** All of these, before calling it done:
   - `actionlint`, or without it the image. It may not know a new runner label yet: ignore that one message, nothing else.

     ```bash
     docker run --rm -v "${PWD}:/repo:ro" -w /repo rhysd/actionlint:1.7.12 -color=false -ignore 'label "ubuntu-26.04" is unknown'
     ```

   - The commands of each `run`, locally, with `bash --noprofile --norc -eo pipefail` as on the runner. Run independent checks at the same time.
   - The same commands on a copy with an error planted in it. Make the copy outside the repository. They have to fail.
   - The rules, line by line: `permissions`, `timeout-minutes`, named image, `shell: bash`, full SHA with version, no value of others in `run`.

   A test that could not run is not a pass. Say which one and why.

6. **Update the documents** in the same change — the places from step 4, and section 1, 2 or 4 of the reference document when a proposal was
   applied or a gap closed.

7. **Hand over.** Tell the user:
   - what changed and what was tested, and that nothing has run on GitHub yet
   - that it takes effect with the push: commit with `utility-git-commit-skill` (type `ci`, no scope), and approve the push separately
   - which run to look at afterwards. For a workflow with `workflow_dispatch` on the default branch, the user can start it in the Actions tab
   - how to undo it: a reverting commit (`utility-git-recovery-skill`), or at once with Actions tab → the workflow → Disable workflow

## Do not

- Weaken a check to make a run green: no `continue-on-error`, no `|| true`, no additional `disable=` in `.shellcheckrc` without a reason that the
  user has seen.
- Start, cancel or re-run a workflow, or delete a run or a cache, without approval. Reading (`gh run list`, `gh run view`) needs none.
- Pipe menu answers into a script of this repository to get it through a runner.
