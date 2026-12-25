# Visual Studio Code

## Manage

### Extensions

> Extension IDs are the source of truth (Marketplace display names change). The workspace SoT is
> `.vscode/extensions.json`; this list mirrors its `recommendations` and `unwantedRecommendations`.
> The reasons are in `.vscode/CLAUDE.md`, sections 3 and 8.2.

* Recommended (`recommendations`)
  * AI
    * Claude Code                                (`anthropic.claude-code`)
  * App
    * CSS
      * Tailwind CSS IntelliSense                (`bradlc.vscode-tailwindcss`)
    * PHP
      * PHP Debug                                (`xdebug.php-debug`)
      * PHP Intelephense                         (`bmewburn.vscode-intelephense-client`)
      * PHPStan                                  (`sanderronde.phpstan-vscode`)
    * Symfony Framework
      * Symfony Language Tools                   (`symfony.language-tools`)
  * Cache
    * Redis for VS Code                          (`redis.redis-for-vscode`)
  * Database
    * Database Client (PostgreSQL)               (`cweijan.vscode-postgresql-client2`)
  * Containers
    * Container Tools                            (`ms-azuretools.vscode-containers`)
  * Tools
    * YAML                                       (`redhat.vscode-yaml`)
    * Prettier - Code formatter                  (`esbenp.prettier-vscode`)
    * shell-format                               (`foxundermoon.shell-format`)
    * ShellCheck                                 (`timonwong.shellcheck`)
    * Markdownlint                               (`davidanson.vscode-markdownlint`)
  * Util
    * Draw.io Integration                        (`hediet.vscode-drawio`)
    * GitHub Pull Requests                       (`github.vscode-pull-request-github`)
* Not recommended (`unwantedRecommendations`) — superseded by the tools above
  * `formulahendry.auto-close-tag`, `formulahendry.code-runner`
  * `junstyle.php-cs-fixer`, `zobo.php-intellisense`, `dbaeumer.vscode-eslint`
  * `xdebug.php-pack` — an extension pack that also installs `zobo.php-intellisense`, which overlaps with Intelephense
  * `thenouillet.symfony-vscode`, `splashmich.symfony-vscode-fixed`
  * `sanderverschoor.vscode-symfony-ux-twig-component`, `stanislav.vscode-twig`, `mblode.twig-language-2`
  * `marcoroth.stimulus-lsp`

### Workspace files - ${PROJECT_PATH}/.vscode

The rules for the workspace files (what may go into them, why each setting is set, debugging, tasks) are in
`.vscode/CLAUDE.md`. This document covers the extension names above and the User settings below.

### Settings

* Application / Proxy

```text
Use Local Proxy Configuration - UnChecked
```

* Extensions / .ipynb Support

```text
Experimental: Serialization - UnChecked
```

#### Language

* PHP

```text
Manage / Settings / PHP Suggest Basic - false
```

#### Keyboard Shortcuts

* Input method and shortcuts — User settings only, a workspace file cannot set this key

```text
"keyboard.dispatch": "keyCode"
```

* ibus

```bash
ibus restart

IBUS_ENABLE_SYNC_MODE=1 code
```

```bash
vi ~/.bashrc

export IBUS_ENABLE_SYNC_MODE=1
export GTK_IM_MODULE=ibus
export QT_IM_MODULE=ibus
export XMODIFIERS=@im=ibus
```

```bash
vi ~/.profile

export IBUS_ENABLE_SYNC_MODE=1
export GTK_IM_MODULE=ibus
export QT_IM_MODULE=ibus
export XMODIFIERS=@im=ibus
```

* keybinding

```bash
ls -la ~/.config/Code/User/keybindings.json

sudo chown $USER:$USER ~/.config/Code/User/keybindings.json
chmod 644 ~/.config/Code/User/keybindings.json
```

```bash
cp ~/.config/Code/User/keybindings.json ~/.config/Code/User/keybindings.json.bak

echo "[]" > ~/.config/Code/User/keybindings.json
```

#### Tools - Copilot

* Copilot

```text
Chat: Disable AI Features - Disable (Checked)
Pgsql › Copilot: Enable   - UnChecked
```

> The workspace file already sets the first one for this repository (`chat.disableAIFeatures`); as a User setting it covers
> every other folder. The second exists only when `ms-ossdata.vscode-pgsql` is installed, which is not on the recommended list.

#### Tools - Gemini Code Assist

* Gemini Code Assist
  * Geminicodeassist: Rules

```text
Always read the GEMINI.md file at the @workspace root before answering.
```

> This repository does not ship a `GEMINI.md` yet; the rule only takes effect once one is added.

* Control + ,

```text
"geminicodeassist.updateChannel": Insiders,
"geminicodeassist.contextualAwareness.enabled": true,
"geminicodeassist.search.maxResults": 10
```

* Control + Shift + P

```text
Developer: Reload Window
```

### Tasks - ${PROJECT_PATH}/.vscode/tasks.json

Excerpt — one task from the workspace file, shown for its shape. The `App - …` tasks need a webapp in `app/`.
While it is empty, only `App - Tutorial - Symfony Framework` works, which creates one.

```json
{
    "version": "2.0.0",
    "tasks": [
        {
            "label": "App - Console - Cache",
            "type": "shell",
            "command": "./scripts/bundle/app/symfony/console/cache.sh",
            "group": "build",
            "presentation": {
                "reveal": "always",
                "panel": "new"
            }
        }
    ]
}
```

## Reference

### IDE

* [VSCode](https://code.visualstudio.com/docs/languages/php)
