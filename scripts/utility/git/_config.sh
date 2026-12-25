#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Config
# ----------------------------------------------------------------------------------------------------------------------
# Sourced only : per-platform git config.

# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Linux - Ubuntu
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Git - Global - Config
  git config --global core.autocrlf input

  # >>>> Git - Local - Config
  if [ -e .git ]; then
    git config --local core.autocrlf input
  fi

elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Mac - MacOS
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Git - Global - Config
  git config --global core.autocrlf input

  # >>>> Git - Local - Config
  if [ -e .git ]; then
    git config --local core.autocrlf input
  fi

elif [[ "${PLATFORM_TYPE}" == MINGW* || "${PLATFORM_TYPE}" == MSYS* || "${PLATFORM_TYPE}" == CYGWIN* ]]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Windows - Native shells (Git Bash, MSYS2, Cygwin)
  # --------------------------------------------------------------------------------------------------------------------
  # `uname -s` never prints "Windows" : WSL2 is Linux (the branch above), native shells are MINGW*, MSYS* or CYGWIN*.
  echo "Unsupported platform: ${PLATFORM_TYPE} — run the scripts under WSL2 on Windows."
  setExit

else
  echo "Please check Operating System : ${PLATFORM_TYPE}"
  setExit
fi

# >>>> Git - Global - Config
echo ">>>> Git - Global"
echo

git config --global --list
echo

# >>>> Git - Local - Config

echo ">>>> Git - Local"
echo

# safe.directory is not set here : Git honors it only in the global or system config and ignores a --local value.
git config --local core.editor vi
git config --local color.ui true
git config --local format.pretty oneline
# merges : recreate merge commits that are not pushed yet instead of flattening them. With true, git pull drops them.
# Edits made by hand inside a merge can be lost when it is recreated, so combine a diverged branch with the command the scripts print.
git config --local pull.rebase merges
git config --local push.default simple

git config --local --list
echo
