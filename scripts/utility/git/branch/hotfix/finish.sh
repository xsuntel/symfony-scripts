#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Hotfix - Finish
# ----------------------------------------------------------------------------------------------------------------------
# Merge the hotfix into the default branch, tag it, and merge back into the open release or develop.

find_project_root() {
    local PROJECT_DIR
    PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    while [[ "${PROJECT_DIR}" != "/" ]]; do
        # The .git of a linked work tree (git worktree) is a file. With -d the search would go on to another repository above it.
        if [[ -e "${PROJECT_DIR}/.git" ]] || [[ -f "${PROJECT_DIR}/.env.app" ]]; then
            echo "${PROJECT_DIR}"
            return 0
        fi
        PROJECT_DIR="$(dirname "${PROJECT_DIR}")"
    done
    return 1
}

if ! PROJECT_PATH=$(find_project_root); then
  echo "[ ERROR ] Project root not found (no .git or .env.app above this script)"; exit 1
fi
PROJECT_NAME=$(basename "$(realpath "${PROJECT_PATH}")")
cd "${PROJECT_PATH}" || exit

# ----------------------------------------------------------------------------------------------------------------------
# Abstract
# ----------------------------------------------------------------------------------------------------------------------

if [ -f "${PROJECT_PATH}/scripts/_abstract.sh" ]; then
  source "${PROJECT_PATH}/scripts/_abstract.sh"
else
  echo "Please check a file : ./scripts/_abstract.sh"; exit 1
fi

# >>>> Git - Branch ( checks · switching · saving · merging )
if [ -f "${PROJECT_PATH}/scripts/utility/git/_branch.sh" ]; then
  source "${PROJECT_PATH}/scripts/utility/git/_branch.sh"
else
  echo "Please check a file : ./scripts/utility/git/_branch.sh"; exit 1
fi

# >>>> Git - Flow ( feature · release · hotfix )
if [ -f "${PROJECT_PATH}/scripts/utility/git/_flow.sh" ]; then
  source "${PROJECT_PATH}/scripts/utility/git/_flow.sh"
else
  echo "Please check a file : ./scripts/utility/git/_flow.sh"; exit 1
fi

# >>>> Environment

setEnvironment() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ENV ] ${PLATFORM_TYPE} - ${PLATFORM_PROCESSOR}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  ENVIRONMENT_NAME=""
  PS3="Menu: "
  select num in "dev" "exit"; do
    case "${REPLY}" in
    1)
      # >>>> Dev Environment
      ENVIRONMENT_NAME="dev"
      break
      ;;
    2)
      echo "exit()"
      setEnd
      ;;
    *)
      echo "[ ERROR ] Unknown Command"
      setEnd
      ;;
    esac
  done

  # select ends without a choice when the input ends (Ctrl-D, non-interactive run).
  # Without this stop the run would pass the confirmation menu as well and merge, delete or force-push.
  if [ -z "${ENVIRONMENT_NAME}" ]; then
    echo
    echo "[ ERROR ] Nothing was selected. Run this script from a terminal."
    setExit
  fi

  echo
  echo "- PROJECT ENV : ${ENVIRONMENT_NAME}"
  echo
}

# >>>> Platform

setPlatform() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Platform"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME} - Git - Preflight"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # Merge and push only after every check and the confirmation.
  git_check_repository
  git_check_clean
  git_fetch_origin
  git_flow_check_finish "hotfix"
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  git_flow_finish
  git_show_log "${BRANCH_DEFAULT}"
}


# ----------------------------------------------------------------------------------------------------------------------
# START
# ----------------------------------------------------------------------------------------------------------------------

setStart

# ----------------------------------------------------------------------------------------------------------------------
# Abstract
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Environment
setEnvironment

# >>>> Platform
setPlatform

# >>>> Project
setProject

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------
setUtility

# ----------------------------------------------------------------------------------------------------------------------
# END
# ----------------------------------------------------------------------------------------------------------------------

setEnd
