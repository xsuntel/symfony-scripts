# README

This project includes some shell-scripts for Full-Stack developers building web applications with the [Symfony Framework](https://symfony.com)

## Environment

* Dev
  * App : PHP 8.5 - Symfony Framework
  * Cache : Redis
  * Database : PostgreSQL (MySQL, MongoDB opt-in via the `database-alt` compose profile)
  * Message : RabbitMQ, Redis
  * Server : Nginx
  * Utility : Git, Docker, pgAdmin
  * Tools : PhpStorm, VSCode

* Prod
  * GCP (Google Cloud Platform) — project default
  * AWS (Amazon Web Services)
  * NCloud (Naver Cloud Platform)
  * On-premise office server

## Platform

* Linux - Ubuntu
* Mac - MacOS
* Windows - WSL2 (Ubuntu)

## Project

* Directory Structure

```text
./                                    ← Repository root
├── app/                              ← Symfony Framework (empty until created by tools/ide/tutorial.sh)
├── diagram/                          ← draw.io diagrams
│   ├── bundle/
│   ├── containers/
│   ├── deploy/
│   └── utility/
├── scripts/                          ← Shell scripts
│   ├── bundle/
│   ├── containers/
│   ├── deploy/
│   └── utility/
├── tools/                            ← Tooling docs (AI assistants, IDEs)
│   ├── ai/                           ← anthropic / google / microsoft
│   └── ide/                          ← phpstorm / vscode
├── .claude/                          ← Claude Code config
├── .github/                          ← GitHub config (PR template, Actions)
├── .idea/                            ← JetBrains IDE workspace config
├── .vscode/                          ← VSCode workspace config
├── .dockerignore
├── .env.app
├── .gitattributes
├── .gitignore
├── .mcp.json
├── .worktreeinclude
├── CLAUDE.md
├── LICENSE
└── README.md
```

### Dev Environment

#### Requirement

* Update your name and email for Git

  ```bash
  git config --global user.name "{Your Name}"
  ```

  ```bash
  git config --global user.email "{Your Email}"
  ```

  ```bash
  git config --global init.defaultBranch main
  # Do not use `credential.helper store`: it writes tokens to ~/.git-credentials in plain text.
  # Prefer the SSH key below; if you need HTTPS, keep the token in memory only.
  git config --global credential.helper "cache --timeout=3600"

  git config --global --list
  ```

#### Authentication

* GitHub — [SSH Key](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/utility/git/AUTHENTICATION.md)

#### Work Directory

* Create a folder (example)

  ```bash
  mkdir -p ~/GitHub

  cd ~/GitHub
  ```

* Download this project

  ```bash
  git clone git@github.com:xsuntel/symfony-scripts.git
  ```

  ```bash
  # No bulk chmod: Git restores the tracked executable bits, and `chmod 775` would also open group write
  # and mark the sourced modules scripts/utility/git/_branch.sh and _flow.sh (tracked as 100644) as changed.
  cd symfony-scripts
  ```

* Update default
  variables : [PHP Supported Versions](https://www.php.net/supported-versions.php) / [Symfony Releases](https://symfony.com/releases)

  ```text
  vi .env.app

  # >>>> PHP
  PHP_VERSION="8.5"                      # required by scripts/bundle/app/php/_install.sh
  SYMFONY_VERSION="{Symfony Releases}"   # used by tools/ide/tutorial.sh
  ```

  `PHP_VERSION` must match `ARG PHP_VERSION` in `scripts/containers/prod/Dockerfile`
  (`scripts/containers/prod/deploy.sh` warns when they differ).

#### New Webapp

* Create a new webapp : [Installing & Setting up the Symfony Framework](https://symfony.com/doc/current/setup.html)

  ```bash
  ./tools/ide/tutorial.sh
  ```

#### Deployment

* Linux - Ubuntu - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/deploy/dev/linux/ubuntu/ABSTRACT.md)
* Mac - MacOS - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/deploy/dev/mac/os/ABSTRACT.md)
* Windows - WSL2 (Ubuntu) - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/deploy/dev/windows/wsl/ABSTRACT.md)

### Prod Environment

#### Public Cloud

* [GCP (Google Cloud Platform)](https://cloud.google.com) - Cloud Run (project default)
* [AWS (Amazon Web Services)](https://aws.amazon.com) - ECS, Elastic Beanstalk, Lightsail (Ubuntu)
* [NCloud (Naver Cloud Platform)](https://www.ncloud.com) - Compute (VM)
* [Hostinger](https://www.hostinger.com) - VPS (not yet run on a real host — see its [Document](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/deploy/prod/hostinger/vps/ABSTRACT.md))

#### On-premise

* Office server - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/scripts/deploy/prod/office/server/ABSTRACT.md)

## Tools

* AI
  * Anthropic - [Claude Code](https://claude.com) - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/tools/ai/anthropic/claude/_ABSTRACT.md)
  * Google - Gemini Code Assist - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/tools/ai/google/gemini/_ABSTRACT.md)
  * GitHub - [Copilot](https://github.com/features/copilot) - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/tools/ai/microsoft/github/_ABSTRACT.md)
* IDE
  * [PhpStorm](https://www.jetbrains.com/phpstorm)    - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/tools/ide/phpstorm/_ABSTRACT.md)
  * [Visual Studio Code](https://code.visualstudio.com)      - [Document](https://github.com/xsuntel/symfony-scripts/blob/main/tools/ide/vscode/_ABSTRACT.md)

## Reference

* [PHP](https://www.php.net)
  * [Symfony Framework](https://symfony.com)
    * [SymfonyCasts](https://symfonycasts.com)

## License

This is available under the MIT License.
