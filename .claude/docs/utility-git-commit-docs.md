# Git Commits — Reference

Commands and examples in the order in which a commit is made. The rules are the source of truth; if the two disagree, follow the rules.
The scope list and the guard are in the rules, section "In this repository".

- `.claude/rules/utility-git-commit-rule.md` — what goes into a commit, messages, approval (source of truth)
- `.claude/skills/utility-git-commit-skill/SKILL.md` — the order: stage → write and review → approval → commit

---

## 1. Staging

```bash
git status --short                               # what changed
git diff --cached --name-status                  # is something staged already
git add scripts/utility/git/_branch.sh           # name only the paths you changed
git diff --cached --stat                         # what goes into the commit
```

| Situation | How |
| --- | --- |
| Another session or the user has files staged | Leave them and commit with `git commit -F <draft> -- <my path>…`. Files you do not name stay staged. `git add` a new file first. The commit takes the current content of the files, not the staged content, so check first that `git diff --name-only -- <my path>…` prints nothing |
| One file has two changes with different purposes | The user splits them with `git add -p <file>` (interactive). Claude can split them by staging a patch that holds only this change: `git apply --cached <patch>`. Do not name the path of such a file when you commit — the rest of its changes would go in too. If splitting is hard, put both into one commit and mention both in the body. When the other change belongs to another session, leave it out and ask the user |
| A file was renamed | Name both the old and the new path |
| Something was staged by mistake | `git restore --staged <path>` — the content of the file does not change |

Two commands narrow down where a secret may be. Both print **file names only**, so no value appears on the screen.

```bash
git diff --cached --name-only | grep -iE '(^|/)\.env|\.(pem|key|p12|pfx|jks)$|(^|/)id_(rsa|ecdsa|ed25519)|credential|secret'
git diff --cached --name-only -i -G'(password|passwd|secret|token|api[_-]?key|private key)'
```

Open the files they list and check whether they hold a real value or only the name of an environment variable or a placeholder. Unstage a
file that holds a real value, then move the value to an environment variable or a secret manager.

## 2. Choosing the type

| Type | When | Example |
| --- | --- | --- |
| `feat` | A new feature or artifact | `feat(skills): add git recovery skill` |
| `fix` | A defect is fixed | `fix(scripts): keep develop when resetting main` |
| `refactor` | Same behavior, better structure | `refactor(scripts): extract push checks into helper` |
| `perf` | Faster | `perf(scripts): read the config once per run` |
| `style` | Formatting or whitespace only | `style(scripts): align section banners` |
| `test` | Tests are added or changed | `test: add sample drafts for commit guard` |
| `docs` | Documents only | `docs(rules): fix stale file references` |
| `build` | Build or dependencies | `build: update locked packages` |
| `ci` | CI pipeline | `ci: add shellcheck workflow` |
| `chore` | Anything that fits nowhere above | `chore: update .gitignore` |
| `revert` | Undoing a commit | `revert: keep develop when resetting main` |

Write the message again when the type does not fit, such as `chore` for a new feature or `refactor` for a bug fix.

## 3. Choosing the scope

- One area: `fix(scripts): …`, `docs(rules): …`
- Below `.claude/`, use the name of the folder (`rules`, `skills`, `docs`).
- Several areas: take the one with the most weight, or leave the scope out — `chore: reorganize claude config`

## 4. Subject

```text
✅ fix(scripts): keep develop when resetting main
✅ feat(skills): add git recovery skill
✅ refactor(scripts)!: rename shared lifecycle helpers   (breaking change)
❌ Fixed a bug.                                (no type, past tense, period)
❌ feat(scripts): añadir menú de limpieza      (not English)
❌ feat(scripts): add cleanup menu.            (period)
❌ feat(scripts): add cleanup menu (#123)      (issue number)
❌ feat(scripts): add an interactive menu that deletes merged local branches and prunes stale remotes   (longer than 72 characters)
```

At most 72 characters, imperative present tense (`add`, `fix` — not `added`, `fixes`), in English.

## 5. Body (optional, at most 3 lines)

Say why the change was made, and leave out what is not in the diff. Wrap each line by hand at 72 characters.

```text
fix(scripts): report a missing draft instead of passing it

A mistyped path ended with exit 0, so the caller read it as a clean
check. Exit 1 now says that nothing was checked.
```

## 6. Reverting commits

The subject that `git revert` writes by itself (`Revert "…"`) does not match the format. Undo with `git revert --no-commit <commit>` and write
the message yourself. Name the reverted commit on the first line of the body. How to choose the way to undo something is in
`utility-git-recovery-skill`.

```text
revert: keep develop when resetting main

This reverts commit 1a2b3c4.
Other PCs still run the old script, which deletes develop.
```

## 7. Writing and reviewing

`utility-git-commit-skill` holds the order. Where author and reviewer agents exist, the two share the work; where they do not, one session goes
through the same steps.

```text
git diff --cached ─▶ write (author) ─▶ commit-message-draft.md ─▶ guard ─▶ review (reviewer) ─▶ commit-message-review.md
   PASS            ─▶ show the message ─▶ user approves ─▶ git commit -F commit-message-draft.md
   REDO            ─▶ write again with the corrections (at most twice) ─▶ after that, show the draft and do not commit
   Could not check ─▶ do not commit, say why (trying again does not help)
```

## 8. Anti-patterns

| Anti-pattern | Instead |
| --- | --- |
| Staging the whole folder with `git add -A` | Name only the paths you changed |
| Several unrelated changes in one commit | Split them by purpose |
| Mentioning a change that is not in the diff (guessing) | Write only what the diff shows |
| A type that does not fit (`chore` for a new feature) | The type that fits the change |
| A subject or body that is not English, or past tense (`added`, `fixed`) | English, imperative (`add`, `fix`) |
| Committing without approval, or pushing on the approval to commit | Ask for the commit and the push separately |

## 9. Checklist

- [ ] Does it hold only files of this task? No secrets?
- [ ] Is it `type(scope): subject` or `type: subject`, with `!` for a breaking change?
- [ ] Does the type fit the change?
- [ ] Is the subject at most 72 characters, imperative and English, without a period or an issue number at the end?
- [ ] Is the body at most 3 lines and does it give the reason? No Markdown, and no footer other than `BREAKING CHANGE:`?
- [ ] Can every claim be verified in the diff?
- [ ] Did the user see the message and approve it?
