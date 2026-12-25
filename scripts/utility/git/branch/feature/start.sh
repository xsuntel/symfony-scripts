#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Feature - Start
# ----------------------------------------------------------------------------------------------------------------------
# Create feature/<name> from develop, or continue on an existing branch.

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

  # Sets the values used by setUtility : BRANCH_NAME (feature/<name>) · BRANCH_CREATE (yes - create it, no - it exists)
  local FEATURE_NAME

  git_check_repository
  git_fetch_origin
  git_flow_check_develop
  git_flow_show_branches

  echo "Enter the feature name. The name of an open branch continues the work on that branch."
  echo -n "feature/"
  if ! read -r FEATURE_NAME; then
    echo
    echo "[ ERROR ] Nothing was entered. Run this script from a terminal."
    setExit
  fi
  echo

  # Upper case clashes on case-insensitive file systems (macOS · Windows), and non-ASCII names differ between machines that normalize differently.
  FEATURE_NAME="${FEATURE_NAME#feature/}"
  if ! echo "${FEATURE_NAME}" | LC_ALL=C grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$'; then
    echo "❌ ERROR: A feature name takes lowercase letters, digits and hyphens only (e.g. login-form) : '${FEATURE_NAME}'"
    setExit
  fi
  BRANCH_NAME="feature/${FEATURE_NAME}"

  if git_flow_list "feature" | grep -qxF "${BRANCH_NAME}"; then
    BRANCH_CREATE="no"
    git_check_clean "${BRANCH_NAME}"
  else
    BRANCH_CREATE="yes"
    git_flow_check_carry "${BRANCH_DEVELOP}" || git_confirm
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  local BEHIND_COUNT

  if [ "${BRANCH_CREATE}" == "yes" ]; then
    git_flow_create "${BRANCH_DEVELOP}"
  else
    git_flow_resume
  fi

  # The longer a branch stays apart, the bigger the conflicts. Whether to merge now depends on the work, so only tell.
  BEHIND_COUNT=$(git rev-list --count "HEAD..refs/remotes/origin/${BRANCH_DEVELOP}")
  if [ "${BEHIND_COUNT}" -gt 0 ]; then
    echo "ℹ️ '${BRANCH_DEVELOP}' has ${BEHIND_COUNT} commit(s) that this branch does not have. To merge them :"
    echo "   git merge -m \"chore: merge ${BRANCH_DEVELOP} into ${BRANCH_NAME}\" origin/${BRANCH_DEVELOP}"
    echo
  fi

  echo "✨ Ready to work on [ ${BRANCH_NAME} ]"
  echo "   When you leave : ./scripts/utility/git/branch/feature/stop.sh"
  echo "   When it is done : ./scripts/utility/git/branch/feature/finish.sh"
  echo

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
