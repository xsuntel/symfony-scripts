#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Stop
# ----------------------------------------------------------------------------------------------------------------------
# Commit work in progress and push develop.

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
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Utility

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  local CURRENT_BRANCH
  BRANCH_NAME="${BRANCH_DEVELOP}"

  echo ">>>> Git - Project"
  echo

  git_check_repository

  CURRENT_BRANCH=$(git_current_branch)
  BRANCH_DEFAULT=$(git_default_branch)

  if [ "${CURRENT_BRANCH}" != "${BRANCH_NAME}" ]; then
    # Work started on the default branch by mistake is taken to develop and saved there. Changes on the branch of other work,
    # such as a feature, must not mix into develop, so stop and tell how to save them on that branch.
    if [ "${CURRENT_BRANCH}" != "${BRANCH_DEFAULT}" ]; then
      git_check_clean
    fi

    # When the files here are of the new history and only the local develop is older than the reset, switching would turn the work tree into old files.
    # When this branch is old history too, or develop is already checked out, commit first and stop at the check before the push.
    if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}" && ! git merge-base HEAD "refs/heads/${BRANCH_NAME}" >/dev/null \
      && ! git merge-base "refs/remotes/origin/${BRANCH_DEFAULT}" "refs/heads/${BRANCH_NAME}" >/dev/null 2>&1; then
      echo "❌ ERROR: Not switched, because local '${BRANCH_NAME}' is older than the reset of '${BRANCH_DEFAULT}'. Move it to the new history and save, in this order :"
      if git_has_changes; then
        git_show_kept
        echo "   git stash -u"
        echo "   ./scripts/utility/git/branch/develop/reset.sh"
        echo "   git stash pop"
        echo "   ./scripts/utility/git/branch/develop/stop.sh"
      else
        echo "   ./scripts/utility/git/branch/develop/reset.sh"
      fi
      setExit
    fi
  fi

  git_switch_branch "${BRANCH_NAME}"
  case $? in
  0) ;;
  2)
    # On the default branch, create develop right here so the changes come along.
    if [ "${CURRENT_BRANCH}" != "${BRANCH_DEFAULT}" ] || ! git switch --no-track -c "${BRANCH_NAME}"; then
      echo "❌ ERROR: There is no '${BRANCH_NAME}' to save to. Create it first :"
      echo "   ./scripts/utility/git/branch/develop/start.sh"
      setExit
    fi
    echo
    ;;
  *) setExit ;;
  esac

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Commit
  # --------------------------------------------------------------------------------------------------------------------

  git_commit_all "${BRANCH_NAME}"

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Push
  # --------------------------------------------------------------------------------------------------------------------

  # The checks before the push must compare with origin as it is now, not with the last fetch.
  git_fetch_origin
  git_push_branch "${BRANCH_NAME}"

  git_show_log

  # Commits on the branch we just left are not pushed with develop either. Tell, so the work can go on from another machine.
  case "${CURRENT_BRANCH}" in
  feature/* | release/* | hotfix/*)
    if git_has_unpushed "${CURRENT_BRANCH}"; then
      echo "⚠️ '${CURRENT_BRANCH}' has commits that are not on origin. To push them, run :"
      echo "   git switch ${CURRENT_BRANCH} && ./scripts/utility/git/branch/${CURRENT_BRANCH%%/*}/stop.sh"
      echo
    fi
    ;;
  esac

  # Commits made right on the default branch are not pushed with develop. Tell, so they do not stay on this machine only. develop/reset.sh handles old history.
  if git merge-base "refs/heads/${BRANCH_DEFAULT}" "refs/remotes/origin/${BRANCH_DEFAULT}" >/dev/null 2>&1; then
    git_check_pushed "${BRANCH_DEFAULT}"
  fi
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
