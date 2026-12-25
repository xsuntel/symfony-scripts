#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Release - Start
# ----------------------------------------------------------------------------------------------------------------------
# Create release/<X.Y.Z> from develop, or continue on the open branch.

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

  # Sets the values used by setUtility : BRANCH_NAME (release/<X.Y.Z>) · BRANCH_CREATE (yes - create it, no - it is open)
  local RELEASE_OPEN

  git_check_repository
  git_fetch_origin

  # With two releases open it is unclear which one takes a fix and which one ships first.
  RELEASE_OPEN=$(git_flow_list_open "release")
  if [ -n "${RELEASE_OPEN}" ]; then
    echo "ℹ️ A release branch is already open. Only one is open at a time, so the work continues on it."
    echo
    BRANCH_CREATE="no"
    git_flow_select "release" "${RELEASE_OPEN}"
    git_check_clean "${BRANCH_NAME}"
    return 0
  fi
  BRANCH_CREATE="yes"

  git_check_clean
  git_flow_check_develop
  git_flow_check_develop_has_default

  if [ "$(git rev-parse "refs/remotes/origin/${BRANCH_DEVELOP}")" == "$(git rev-parse "refs/remotes/origin/${BRANCH_DEFAULT}")" ]; then
    echo "ℹ️ There are no commits to release. '${BRANCH_DEVELOP}' and '${BRANCH_DEFAULT}' are the same."
    setEnd
  fi

  git_flow_read_version "release"
  git_flow_check_order "release"
  BRANCH_NAME="release/${BRANCH_VERSION}"

  echo ">>>> Commits to release ( origin/${BRANCH_DEFAULT}..origin/${BRANCH_DEVELOP} )"
  echo
  git_show_commits "refs/remotes/origin/${BRANCH_DEFAULT}..refs/remotes/origin/${BRANCH_DEVELOP}"

  echo "⚠️  This creates '${BRANCH_NAME}' from 'origin/${BRANCH_DEVELOP}' and pushes it to origin."
  echo "   It takes release preparation only : bug fixes, version numbers, documents. New features go to '${BRANCH_DEVELOP}'."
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
    git_flow_create "${BRANCH_DEVELOP}"
    # Push it right away so the scripts on other machines know that a release is open.
    git_push_branch "${BRANCH_NAME}"
  else
    git_flow_resume
  fi

  echo "✨ Ready to prepare the release on [ ${BRANCH_NAME} ]"
  echo "   When you leave : ./scripts/utility/git/branch/release/stop.sh"
  echo "   To release : ./scripts/utility/git/branch/release/finish.sh"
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
