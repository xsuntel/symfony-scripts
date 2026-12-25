# Tools - IDE - VSCode · Workspace Guide

> Applies to work on `.vscode/**`. Shared rules (response style, tone, accuracy) are in the root `CLAUDE.md`.
>
> **Document order (upper to lower; the lower one adds detail):** root `CLAUDE.md` → `.claude/rules/**` → the `CLAUDE.md` of a directory (this
> file included). `tools/ide/vscode/_ABSTRACT.md` covers installation, `tools/ide/vscode/_CONFIG.md` the extension names and the User settings.
>
> **Same structure:** several repositories use the same sections and the same common keys in `settings.json`; the canonical copy is
> `~/.claude/.vscode/` (Korean). This is the English edition, so port the content, not the text. Whatever applies only here belongs in
> `## 8. In this repository`. After changing a common part, ask the user whether the other repositories should follow.

---

## 1. Summary (read first)

- **The JSON files are the real thing.** Each one is the source of truth for its settings, extensions, tasks or debug configurations. This
  document explains why they are set that way and how to change them. When the two disagree, measure the JSON and correct this document.
- **The settings are for PHP/Symfony + JavaScript/Stimulus**, and for the shell scripts that make up most of this repository. `app/` is an empty
  placeholder, so the app settings take effect once a webapp exists (section 8).
- **Settings that fit the repository go into the workspace, personal choices into the User settings.** Keyboard shortcuts are personal too.
- **Check before you answer.** Extensions, versions, prices and setting keys change often. Do not guess.

---

## 2. Files

| File | Content | Explained in |
|---|---|---|
| `extensions.json` | Recommended and unwanted extensions | Sections 3 and 8.2 |
| `settings.json` | Editor, saving, formatting, Git and terminal settings, plus the app settings | Sections 4 and 8.3 |
| `tasks.json` | Console, quality, test and security checks, tutorial, container and dev machine deployment, 18 Git tasks, ShellCheck | Section 5 |
| `launch.json` | Xdebug and browser debugging | Section 8.4 |
| `symfony.code-snippets` | Snippets for PHP and Stimulus — only this repository has them | Section 8.5 |

**Files that do not belong here** (user decision, 2026-12-25):

- `keybindings.json` — VSCode reads keyboard shortcuts only from the user profile (checked in 1.151.1).
- `*.code-profile` — an exported profile ages separately from `extensions.json`, and importing it can install unwanted extensions.

The `!.vscode/…` lines in `.gitignore` have no effect, because no line before them excludes the directory. Every file placed in `.vscode/` is
tracked, so keep personal files out.

---

## 3. Extensions (`extensions.json`)

| Group | Extension | Reason |
|---|---|---|
| Recommended (`recommendations`) — common | `anthropic.claude-code` | Claude Code integration |
| | `esbenp.prettier-vscode` | Default formatter in `settings.json` (section 4.1) |
| | `hediet.vscode-drawio` | Editing `diagram/**/*.drawio` |
| | `github.vscode-pull-request-github` | Reading pull requests |
| Recommended — app | PHP, Symfony, Tailwind, database, container, YAML, shell and Markdown extensions | Section 8.2 |
| Not recommended (`unwantedRecommendations`) | Overlaps with a recommended extension, or maintenance could not be confirmed | Section 8.2 |

- The second list only hides suggestions. It neither disables an installed extension nor prevents installing one.
- No extension for browsing the history is recommended (user decision, 2026-12-25). Git History (`donjayamanne.githistory`) has had no release
  since 2023-03-05. Use the Source Control Graph and the Timeline that VSCode ships.
- When you add or remove an extension, check its name and maintenance status in the Marketplace, and change `extensions.json` and the tables here
  and in `tools/ide/vscode/_CONFIG.md` together. Ask the user before moving an unwanted extension to the recommended list.
- Before recommending an extension pack, check that it does not install anything from the unwanted list `[MUST]`.

---

## 4. Settings (`settings.json`)

### 4.1 Saving, formatting, indentation

**Auto save does not format.** With `files.autoSave: afterDelay`, `editor.formatOnSave` only runs on an explicit save (`Ctrl+S`).

| Language | Formatted on an explicit save | Indentation |
|---|---|---|
| `[json]`, `[jsonc]`, `[yaml]`, `[dockercompose]` | Prettier | 2 |
| `[markdown]` | No | 4 (default) |
| `[shellscript]` | No | 2 |
| `[dotenv]` | No | 4 (default) |
| `[php]`, `[twig]` | No | 4, 2 (an existing Twig file keeps its own width) |
| Everything else | Only the languages that Prettier supports | 4 (default) |

- **Do not turn Markdown formatting on** `[MUST]`. Prettier would rewrite 66 of the 81 tracked files (measured 2026-12-25), including the
  `utility-git-*` documents and `scripts/utility/git/*.md`, which are kept in line with a canonical copy.
- **Never format shell scripts on save** `[MUST]`. The scripts are not written to `shfmt` output, and shell-format passes `editor.tabSize` to
  `shfmt -i`. Formatting all 105 tracked scripts would change about 5,600 lines with 2 spaces and about 26,600 with 4 (measured 2026-12-25).
  Script bodies use 2 spaces; only the function `find_project_root` uses 4. The formatter stays assigned for a manual run on a selected file.
- **Do not format PHP on save** `[MUST]`. The output of the Intelephense formatter breaks the `@Symfony` rules of PHP-CS-Fixer, for example the
  spaces around the `.` operator. Clean up PHP from the command line (section 8.2).
- `editor.detectIndentation` is off, so the editor does not follow the indentation it finds in a file. When you add a language that does not use 4
  spaces, set its `editor.tabSize` as well. **Only Twig has it on:** new templates use 2 spaces, but component templates in existing projects often use
  4, and the editor should keep the width of the file.
- VSCode opens `settings.json`, `tasks.json`, `launch.json` and `extensions.json` as `jsonc`. A change to `[json]` alone does not reach them.
- Prettier takes its width from `prettier.tabWidth` (default 2), not from `editor.tabSize`. A `.prettierrc.json` in the app overrides both.
- Before you turn on formatting for another language, measure how many tracked files it would change `[MUST]`.

### 4.2 Terminal, AI, Git

- **Leave out `terminal.integrated.sendKeybindingsToShell`.** When it is `true`, the terminal skips the VSCode shortcuts, and the line break for
  Claude Code (`Shift+Enter`) in the user profile stops working. To send one key to the shell, add `-<command ID>` to
  `terminal.integrated.commandsToSkipShell`.
- **`chat.disableAIFeatures: true`** — Claude Code does the AI work here, so the AI features built into VSCode (chat, inline suggestions) are off.
  It replaces `github.copilot.enable`, which turned off inline suggestions only.
- **`git.enableSmartCommit: false`** (user decision, 2026-12-25) — when it is on and nothing is staged, VSCode commits every change, against
  `.claude/rules/utility-git-commit-rule.md`. The key is written out because a User setting could otherwise turn it on. VSCode still
  offers to commit everything: decline, and stage the paths you changed.
- `git.confirmSync` is left out here (section 8.6).

### 4.3 Writing rules

- Leave out personal choices such as themes, fonts and line height.
- Use only keys that VSCode or a recommended extension registers `[MUST]`. An unknown key is ignored without an error. When an extension leaves the
  list, remove its keys too. Look up extension keys and the type of their values in `contributes.configuration` of
  `~/.vscode/extensions/<extension>/package.json`, and VSCode keys in `Preferences: Open Settings (UI)`. Replace a deprecated key with the one it names.
- Leave out application-scoped keys (`window.titleBarStyle`, `window.menuBarVisibility`, `keyboard.dispatch`, `update.mode`). VSCode ignores them in a
  workspace file. Set them in the User settings.
- Use only language IDs that VSCode or a recommended extension provides, in `[language]`, `files.associations` and `emmet.includeLanguages`. Nothing
  provides `nginx`, so nginx files keep the built-in `properties` highlighting (`*.conf`).
- **Do not map compose files to `yaml`.** That hides the built-in language ID `dockercompose`, and the Compose menu entries of the recommended
  Container Tools extension disappear (manifest of 2.5.2).
- No comments in these files. VSCode accepts them, but `jq` does not. Write the reason here instead.
- When you show settings in a conversation, explain the purpose of each entry and write JSON that can be pasted as it is.

---

## 5. Tasks (`tasks.json`)

List them with `jq -r '.tasks[].label' .vscode/tasks.json`.

| Label | Runs |
|---|---|
| `App - Console - …` | `./scripts/bundle/app/symfony/console/{assets,cache,database,message}.sh` |
| `App - Quality - …` | PHPStan twice (`(Problems)` lists the findings in the Problems view), PHP-CS-Fixer `(Check)` |
| `App - Test - PHPUnit`, `App - Security - Composer Audit` | `vendor/bin/phpunit` (default test task), `composer audit` |
| `App - Tutorial - Symfony Framework` | `./tools/ide/tutorial.sh` — creates the webapp in `app/` |
| `Docker - Containers - Test - Deploy` | `./scripts/containers/test/deploy.sh` — replaces a running prod container |
| `Scripts - Dev Environment - Deploy`, `Status` | `./scripts/deploy/dev/{deploy,status}.sh` — picks the Ubuntu, WSL or macOS tree |
| `Utility - Git - Branch - Develop - …` (`Start working`, `Stop working`, `Reset`) | `./scripts/utility/git/branch/develop/{start,stop,reset}.sh` |
| `Utility - Git - Branch - {Feature,Release,Hotfix} - …` (`Start working`, `Stop working`, `Finish`, `Reset`) | `./scripts/utility/git/branch/{feature,release,hotfix}/{start,stop,finish,reset}.sh` |
| `Utility - Git - Branch - Main - …` (`Merge`, `Rebase`, `Clear`) | `./scripts/utility/git/branch/main/{merge,rebase,clear}.sh` |
| `Utility - Shell - ShellCheck` | `shellcheck --external-sources --rcfile=scripts/.shellcheckrc $(find scripts -type f -name '*.sh')` |

- **The `App - …` tasks need a webapp in `app/`.** While it is empty, only the tutorial task works.
- **The user runs the Git tasks and `Scripts - Dev Environment - Deploy`** `[MUST]`. Claude names the task, the values to enter and what it affects
  (`.claude/rules/utility-git-branch-rule.md`). All Git tasks except `Feature - Start working` can change the remote, and `Main - Clear` replaces the
  history of the remote `main` with one commit and force-pushes it. `Deploy` changes packages and `/etc` with administrator rights. What each script
  does is defined in `scripts/utility/git/ABSTRACT.md` and `scripts/CLAUDE.md`.
- **Check the stage of the repository before choosing a Git task**, with the command in `.claude/rules/utility-git-flow-rule.md` → "The two stages".
  In the main-only stage, `Develop - Start working` and `Develop - Stop working` create `develop` and move the repository to the Git-flow stage.
- The ShellCheck task covers `scripts/` only. Check a script under `tools/` with `shellcheck --rcfile=scripts/.shellcheckrc <file>`.
  `.claude/scripts/statusline.sh` comes from another project and is only checked with `bash -n`.
- Labels follow `{area} - {tool} - {group} - {action}`. Leave the group out when there is none, and chain groups when one is not enough
  (`Branch - Main`).
- A task calls a script of this repository. Only checks that run a single tool as it is (`vendor/bin/*`, `composer`, ShellCheck) spell out the command.
  When a script moves or is renamed, change `tasks.json` in the same commit.

---

## 6. Making changes

- When you change a JSON file, update the matching section here and the documents listed in section 8 in the same change.
- For an extension that needs a paid license (such as Intelephense Premium), state the price and terms and offer a free alternative.

---

## 7. Avoid

- Recommending an unwanted extension, or one whose maintenance is not confirmed (at most as an alternative).
- Creating the files that section 2 rules out.
- Offering a repository setting as a User setting, or putting a personal choice into the workspace.
- Quoting versions, prices or setting keys that you have not checked.
- Suggestions that assume another framework such as Laravel (at most as an alternative).

---

## 8. In this repository

Other Symfony projects copy this directory. The paths assume the `app/` layout: `${workspaceFolder}/app/...` does not exist here until
`tools/ide/tutorial.sh` has created a webapp.

**Documents to update together:** the extension names in `tools/ide/vscode/_CONFIG.md`, the directory trees in the root `CLAUDE.md` and `README.md`,
the task label quoted in `scripts/CLAUDE.md`, and the Copilot setting in `tools/ai/microsoft/github/_ABSTRACT.md`. Everything is written in English,
comments and messages included (root `CLAUDE.md` → Documentation Language and Response Constraints).

### 8.1 Technology stack

| Area | Stack | Note |
|---|---|---|
| Backend | PHP 8.5 + Symfony 8 | Once a webapp exists, take the versions from `app/composer.json` |
| Templates | Twig | Standard Symfony setup |
| Frontend | JavaScript + Stimulus (Hotwire) | AssetMapper, no Webpack |
| Local run | Symfony CLI (PHP on the host) + dev containers (Redis, PostgreSQL, RabbitMQ) | Ask when the setup is different |

### 8.2 App extensions

| Purpose | Recommended extension | Rule |
|---|---|---|
| PHP language support | `bmewburn.vscode-intelephense-client` | The PHP suggestions and checks built into VSCode are off (`php.suggest.basic`, `php.validate.enable: false`) |
| Debugging | `xdebug.php-debug` | Xdebug 3 on port 9003 (section 8.4). The pack `xdebug.php-pack` also installs the unwanted `zobo.php-intellisense`, so it is not used |
| Static analysis | `sanderronde.phpstan-vscode` | `configFile` looks for `phpstan.neon`, then `phpstan.dist.neon` |
| Symfony, Twig, Stimulus | `symfony.language-tools` | The official extension, and the only one for Symfony. It also provides the language ID `twig` |
| Tailwind | `bradlc.vscode-tailwindcss` | `tailwindCSS.includeLanguages` treats Twig and PHP as HTML |
| Formatting JS, CSS, JSON, YAML | `esbenp.prettier-vscode` | No `.prettierrc.json` here. A project adds its own in `app/`. ESLint is not used |
| Shell, documents | `timonwong.shellcheck`, `foxundermoon.shell-format`, `davidanson.vscode-markdownlint` | The ShellCheck extension finds `scripts/.shellcheckrc` from the folder of the script, so no path or argument is set. Scripts under `tools/` are outside that file |
| Data, containers | `redis.redis-for-vscode`, `cweijan.vscode-postgresql-client2`, `ms-azuretools.vscode-containers`, `redhat.vscode-yaml` | VSCode ships the `dotenv` language, so `mikestead.dotenv` is left out. `ms-azuretools.vscode-docker` only pulls in Container Tools and is left out too |

- **PHP-CS-Fixer runs from the command line** (`app/vendor/bin/php-cs-fixer`, or the task `App - Quality - PHP-CS-Fixer (Check)`). Its extension is
  unwanted, so `php-cs-fixer.*` keys have no effect.
- **Twig has no formatter.** Check templates with `php bin/console lint:twig`.

### 8.3 App settings

- **Formatting on save** is on for the languages that section 4.1 does not exclude. It would change 1 of the 5 tracked YAML files
  (`.github/workflows/composer-audit.yaml`) and none of the JSON files (Prettier 3.7.4, measured 2026-12-25).
- **Never put `vendor` into `files.exclude`** `[MUST]`. Intelephense inherits that list, leaves `vendor` out of its index, and reports every Symfony
  and Doctrine type as undefined. This file had that defect until 2026-12-25. Use `search.exclude` to keep `vendor` out of search results and
  `files.watcherExclude` to keep it out of file watching.
- **An array replaces the default of the extension; it is not merged with it.** Repeat the defaults that matter.
  - `intelephense.files.exclude` — keep `**/vendor/**/{Tests,tests}/**` and `**/vendor/**/vendor/**`.
  - `intelephense.references.exclude` — keep the default `**/vendor/**`.
  - `intelephense.stubs` — a missing stub makes Intelephense report existing functions as undefined (`random` holds `random_bytes()`, `uri` the PHP 8.5
    `Uri\` classes). Do not list extensions that were removed from PHP (`mcrypt`, `recode`, `regex`).
- `intelephense.environment.phpVersion` matches the PHP version of the project (now `8.5`).
- `intelephense.diagnostics.undefinedVariables` is a string (`on`, `local`, `off`), not `true`.

### 8.4 Debugging (`launch.json`)

| Configuration | Purpose |
|---|---|
| `Debug for PHP` | Waits for Xdebug on port 9003 |
| `Debug for Javascript` | Browser only |
| `Debug for Javascript (Xdebug)` | Adds `?XDEBUG_SESSION_START=1` to the first request, which sets the `XDEBUG_SESSION` cookie |
| `Debug for Web App` | `Debug for PHP` + `Debug for Javascript (Xdebug)` |

- The dev Xdebug uses `start_with_request=trigger` (`scripts/bundle/app/php/dev/{cli,fpm}/conf.d/20-xdebug.ini`). **A request without the trigger
  never stops at a breakpoint.** The debugger opens a browser with its own profile, without your Xdebug browser extension, so the URL sets the cookie.
  On the command line, run `XDEBUG_TRIGGER=1 php bin/console …`.
- The browser configurations need Chrome. The port `8002` matches `http.port` in `scripts/deploy/dev/.symfony.local.yaml`.
- **There is no container configuration**, because no container here can be debugged: the `prod` and `test` images ship without Xdebug, and the dev
  compose stack has no PHP service. Once a container with Xdebug exists, add
  `"pathMappings": { "/var/www/app": "${workspaceFolder}/app" }` to the PHP configuration and use the port that container publishes.

### 8.5 Snippets and code

- `symfony.code-snippets` (prefixes `sym-service`, `sym-entity`, `sym-command`, `stim-controller`) follows the root `CLAUDE.md`:
  `declare(strict_types=1)`, every needed `use` statement and constructor promotion; for Stimulus semicolons, single quotes and 4 spaces.
- Code in answers, secrets and security follow the root `CLAUDE.md` (Security Guidelines, Response Behavior).

### 8.6 Differences from the canonical copy

- `git.confirmSync: false` is left out. It makes VSCode pull and push without asking, and projects that copy this directory should decide that
  in their User settings.
- `git.enableSmartCommit`, `chat.disableAIFeatures`, `[jsonc]` and the five keys that turn off background detection and downloads (`git.autofetch`,
  `remote.autoForwardPorts`, `debug.javascript.autoAttachFilter`, `npm.autoDetect`, `js/ts.tsserver.automaticTypeAcquisition.enabled`) were taken over
  from the canonical copy on 2026-12-25.
- The PHPStan tasks do not warm up the test cache first. A project that uses `phpstan-symfony` needs it: add a task that runs
  `APP_ENV=test php bin/console cache:warmup` in `app/` and name it in `dependsOn`.
