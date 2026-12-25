#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Deploy
# ----------------------------------------------------------------------------------------------------------------------
# Router: picks this machine's platform tree and hands the run to its deploy.sh, which owns the whole lifecycle
# (setStart, the dev menu, on Ubuntu/WSL2 the temporary NOPASSWD sudoers window, setEnd). Run it - do not source it.
#
# The platform deploy.sh files are entry points that bootstrap themselves, so they are exec'd, not sourced:
# sourcing one would repeat find_project_root/_abstract.sh and end this shell at its setEnd (exit 0).

find_project_root() {
    local PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    while [[ "${PROJECT_DIR}" != "/" ]]; do
        if [[ -d "${PROJECT_DIR}/.git" ]] || [[ -f "${PROJECT_DIR}/.env.app" ]]; then
            echo "${PROJECT_DIR}"
            return 0
        fi
        PROJECT_DIR="$(dirname "${PROJECT_DIR}")"
    done
    return 1
}

PROJECT_PATH=$(find_project_root)
PROJECT_NAME=$(basename "$(realpath "${PROJECT_PATH}")")
cd "${PROJECT_PATH}" || exit

# ----------------------------------------------------------------------------------------------------------------------
# Abstract
# ----------------------------------------------------------------------------------------------------------------------

# Written out by hand: this repository has no source_file helper (scripts/CLAUDE.md, Shared Function Pattern).
if [ -f "${PROJECT_PATH}/scripts/_abstract.sh" ]; then
  source "${PROJECT_PATH}/scripts/_abstract.sh"
else
  echo "Please check a file : ./scripts/_abstract.sh"; exit 1
fi

# >>>> Platform

setPlatform() {
  local PLATFORM_TREE
  local PLATFORM_SCRIPT

  if [ "${PLATFORM_TYPE}" == "Linux" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Linux - Ubuntu · Windows - WSL2
    # ------------------------------------------------------------------------------------------------------------------
    # WSL2 reports "Linux" too, and linux/ubuntu/deploy.sh does not refuse it - only windows/wsl/deploy.sh checks the
    # kernel. Split here with that same test, or WSL2 gets the desktop and firewall modules its own tree leaves out.
    if grep -qi "microsoft" /proc/sys/kernel/osrelease; then
      echo ">>>> Windows - WSL2"
      PLATFORM_TREE="windows/wsl"
    else
      echo ">>>> Linux - Ubuntu"
      PLATFORM_TREE="linux/ubuntu"
    fi

  elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Mac - MacOS
    # ------------------------------------------------------------------------------------------------------------------
    echo ">>>> Mac - MacOS"
    PLATFORM_TREE="mac/os"

  elif [ "${PLATFORM_TYPE}" == "Windows" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Windows - WSL2
    # ------------------------------------------------------------------------------------------------------------------
    # NOTE: unreachable - _abstract.sh sets PLATFORM_TYPE from `uname -s`, which never prints "Windows" (WSL2 prints
    #       "Linux" and is routed above; Git Bash prints "MINGW64_NT-..." and falls to the else).
    #       Kept for the 3-way platform shape.
    echo ">>>> Windows - WSL2"
    PLATFORM_TREE="windows/wsl"

  else
    echo "Please check Operating System"
    setExit
  fi

  PLATFORM_SCRIPT="scripts/deploy/dev/${PLATFORM_TREE}/deploy.sh"
  if [ ! -f "${PROJECT_PATH}/${PLATFORM_SCRIPT}" ]; then
    echo "Please check a file : ./${PLATFORM_SCRIPT}"
    setExit
  fi

  # >>>> Terminal - the dev menu is a `select`: on EOF it ends with no choice, and the platform script then carries on
  #      into setPlatform with ENVIRONMENT_NAME empty instead of stopping. Refuse before anything runs.
  if [ ! -t 0 ]; then
    echo "Please run from a terminal : ./${PLATFORM_SCRIPT} asks for the environment"
    setExit
  fi

  echo ">>>> ${PLATFORM_SCRIPT}"
  echo

  # ${BASH} is the interpreter running this file, so `bash <this>` and `bash <platform script>` behave the same.
  exec "${BASH}" "${PROJECT_PATH}/${PLATFORM_SCRIPT}"
}

# ----------------------------------------------------------------------------------------------------------------------
# START - setStart … setEnd belong to the platform script; this file only routes to it
# ----------------------------------------------------------------------------------------------------------------------

setPlatform
