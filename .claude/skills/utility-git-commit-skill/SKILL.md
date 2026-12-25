---
name: utility-git-commit-skill
description: "Stages only the files that this task changed, writes and reviews an English commit message in the Conventional Commits format, and commits after the user approves it. Always use it for natural requests such as 'commit this', 'commit message', 'write a commit message', 'stage the changes' or 'split this into commits', in any language. Not for 'git commit -m' requests that already give the message. For changing or undoing a commit that exists use utility-git-recovery-skill."
---

# Git Commit Skill

Stage only the changes of this task, write and review an **English** message in the Conventional Commits format, and commit **after the user
approves it**.

- `.claude/rules/utility-git-commit-rule.md` — what goes into a commit, messages, approval (source of truth)
- `.claude/docs/utility-git-commit-docs.md` — staging commands, type table, subject and body examples
- `.claude/skills/utility-git-branch-skill/SKILL.md` — creating and cleaning up branches

Draft: `./.claude/tmp/utility/git/commit-message-draft.md`; review: `commit-message-review.md` in the same folder. Both are gitignored.

---

## Workflow

1. **Read the rules and the state**
   - The scope list and the guard are in the rules, section "In this repository".

     ```bash
     git fetch origin
     git status --short --branch
     git diff --cached --name-status          # already staged
     git ls-remote --heads origin develop     # output means Git-flow stage
     ```

   - Decide on the branch (`utility-git-flow-rule.md` → The two stages).

     | Current branch | `origin` has no `develop` | `origin` has `develop` |
     | --- | --- | --- |
     | `main` | Commit here | Do not commit. After approval, switch with `git switch develop` — the changes come along — and check the state again. If another session uses the same folder, do not switch but ask the user |
     | Any other branch | Commit here. The branch of a temporary work tree is not pushed but merged into `main` (`utility-git-branch-docs.md`, section 5) | Commit here |

   - When the branch is behind `origin` or has diverged, when a merge or rebase is in progress, or on a detached HEAD, do not commit. Go to
     `utility-git-branch-skill`.

2. **Stage**
   - Pick the paths that this task changed. When you are not sure which ones they are, show the list and ask.
   - When there are several purposes, suggest separate commits and go through them one by one.
   - Stage by path: `git add <path>…`. Do not use `git add -A` or `git add .`.
   - Look for secrets with the two commands in section 1 of the reference document. When you find a real value, stop and say so.
   - When there is nothing to commit, say so and stop.

3. **Write**
   - If the repository has a `utility-git-commit-author` agent, call it for the draft. When another session has files staged, pass on the paths of
     this commit too.
   - Otherwise write it yourself. The draft file holds **only the raw commit message** — no heading, code fence or explanation.

4. **Review**
   - If there is a `utility-git-commit-reviewer` agent, call it for the review. Otherwise run the guard named in the rules and compare what the
     guard cannot see ("Quality gate" in the rules) with the diff yourself.
   - **PASS** → step 5.
   - **REDO** → start again from step 3 with the corrections, **at most twice**. After that, do not commit; show the last draft and say that the
     automatic review reached its limit and the user has to look at it.
   - **Could not check** (guard exit code `1` or a failed run, `UNCHECKED` in the review) → do not commit and say why. Trying again does not help.

5. **Approval and commit**
   - Show the message in a ` ```text ` block together with the list of files, and ask whether to commit. PASS is not approval to commit. A
     permission prompt does not replace this step: it shows the command, not the message `[MUST]`.
   - After approval, commit and report the hash and the message. Read the draft again right before the commit and check that it is still the
     approved message — another session in the same folder writes to the same file.

     ```bash
     git commit -F ./.claude/tmp/utility/git/commit-message-draft.md
     ```

   - When something else is staged too, or another session uses the same folder, name the paths. Such a commit takes the current content of the
     files, not the staged content, so check first that the first command prints nothing. If it lists a file and the change belongs to this task,
     stage it and start again from step 3. Otherwise do not commit but ask the user.

     ```bash
     git diff --name-only -- <path>…
     git commit -F ./.claude/tmp/utility/git/commit-message-draft.md -- <path>…
     ```

   - If the user wants changes, treat them as corrections and start again from step 3. Without approval, do not commit; only name the path of the
     draft.

6. **Pushing is separate** — approval to commit is not approval to push.
   - Main-only stage: when the user wants to push, run `git push origin main` after approval. If it is rejected, do not force it but
     look at `git merge-base HEAD origin/main` after `git fetch origin`. When it prints a commit, another PC pushed something in the meantime: after
     approval, put the commits of this PC on top with `git pull --rebase origin main` and push again. If a file was taken out of Git
     (`git rm --cached`), a rebase deletes it from the folder: combine with the `git merge` command in section 1 of `utility-git-branch-docs.md`. When it prints nothing, another PC reset the
     history: go to `utility-git-branch-skill`.
   - Git-flow stage: name the `stop.sh` in the folder of that branch. It pushes existing commits too.
