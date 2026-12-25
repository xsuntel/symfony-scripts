#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Hotfix - Start
# ----------------------------------------------------------------------------------------------------------------------
# Create hotfix/<X.Y.Z> from the default branch, or continue on the open branch.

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

  # Sets the values used by setUtility : BRANCH_NAME (hotfix/<X.Y.Z>) · BRANCH_CREATE (yes - create it, no - it is open)
  local HOTFIX_OPEN

  git_check_repository
  git_fetch_origin

  # With two hotfixes open, finishing one can make the version of the other unreleasable. Collect bugs to fix together on one branch.
  HOTFIX_OPEN=$(git_flow_list_open "hotfix")
  if [ -n "${HOTFIX_OPEN}" ]; then
    echo "ℹ️ A hotfix branch is already open. Only one is open at a time, so the work continues on it."
    echo
    BRANCH_CREATE="no"
    git_flow_select "hotfix" "${HOTFIX_OPEN}"
    git_check_clean "${BRANCH_NAME}"
    return 0
  fi
  BRANCH_CREATE="yes"

  # A fix started in a hurry right on the default branch comes along. The menu below asks for both at once.
  git_flow_check_carry "${BRANCH_DEFAULT}"

  git_flow_read_version "hotfix"
  git_flow_check_order "hotfix"
  BRANCH_NAME="hotfix/${BRANCH_VERSION}"

  echo "⚠️  This creates '${BRANCH_NAME}' from 'origin/${BRANCH_DEFAULT}' and pushes it to origin."
  echo "   It takes urgent bug fixes for the released version only."
  echo
  git_confirm
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  if [ "${BRANCH_CREATE}" == "yes" ]; then
    git_flow_create "${BRANCH_DEFAULT}"
    # Push it right away so the scripts on other machines know that a hotfix is open.
    git_push_branch "${BRANCH_NAME}"
  else
    git_flow_resume
  fi

  echo "✨ Ready to fix the bug on [ ${BRANCH_NAME} ]"
  echo "   When you leave : ./scripts/utility/git/branch/hotfix/stop.sh"
  echo "   To release : ./scripts/utility/git/branch/hotfix/finish.sh"
  echo

  # A fix that was already committed on the default branch is not on origin, so this branch does not have it either.
  if git_has_unpushed "${BRANCH_DEFAULT}" && ! git merge-base --is-ancestor "refs/heads/${BRANCH_DEFAULT}" HEAD \
    && git merge-base "refs/heads/${BRANCH_DEFAULT}" HEAD >/dev/null; then
    echo "⚠️ This branch does not have the commits that are only on local '${BRANCH_DEFAULT}'. If they fix this bug, merge them :"
    echo "   git merge -m \"chore: merge ${BRANCH_DEFAULT} into ${BRANCH_NAME}\" ${BRANCH_DEFAULT}"
    echo
  fi

  git_show_log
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
