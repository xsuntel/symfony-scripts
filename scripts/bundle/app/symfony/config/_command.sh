#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - Command (Symfony CLI)                         https://symfony.com/download
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Linux - Ubuntu
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> App - PHP - Symfony CLI
  if [ ! -f /bin/symfony ]; then
    (
      cd /tmp || return

      curl -1sLf 'https://dl.cloudsmith.io/public/symfony/stable/setup.deb.sh' | sudo -E bash
      sudo apt install symfony-cli
      echo

      # >>>> Install nodejs packages
      addPackageList="libnss3-tools"
      apt_install_packages "${addPackageList}"

      #symfony local:server:ca:install
    )
  fi

elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Mac - MacOS                           https://symfony.com/doc/current/setup/symfony_server.html#getting-started
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> App - PHP - Symfony CLI
  # Installed through the Homebrew tap so no sudo is needed: /usr/local/bin is root-owned on
  # Apple Silicon, whereas the brew prefix is user-owned and already on PATH (no codesign step).
  if ! command -v symfony >/dev/null 2>&1; then
    brew install symfony-cli/tap/symfony-cli
    echo
  fi

elif [ "${PLATFORM_TYPE}" == "Windows" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Windows - WSL2
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> App - PHP - Symfony CLI
  if [ ! -f "C:\Program Files\Symfony\symfony.exe" ]; then
    # >>>> Scoop
    Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
    irm get.scoop.sh | iex
    # >>>> App - PHP - Symfony-CLI
    scoop install symfony-cli
  fi

else
  echo "Please check Operating System"
  setExit
fi
