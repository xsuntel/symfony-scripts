#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Start
# ----------------------------------------------------------------------------------------------------------------------
# Update develop from origin and take in the commits of the default branch; create develop if there is none.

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
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Utility

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  local ref
  BRANCH_NAME="${BRANCH_DEVELOP}"

  echo ">>>> Git - Project"
  echo

  git_check_repository
  git_check_clean

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Fetching from origin
  # --------------------------------------------------------------------------------------------------------------------

  echo "🔍 Step 1 : Fetching from remote..."
  echo

  git_fetch_origin

  # Switching to a develop older than a reset turns the work tree into old files, maybe without this very script. Check before switching.
  for ref in "refs/heads/${BRANCH_NAME}" "refs/remotes/origin/${BRANCH_NAME}"; do
    if git show-ref --verify --quiet "${ref}"; then
      git_check_related "${ref}" "${BRANCH_NAME}"
    fi
  done

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Updating develop
  # --------------------------------------------------------------------------------------------------------------------

  echo "🔄 Step 2 : Updating ${BRANCH_NAME} from origin..."
  echo

  git_switch_branch "${BRANCH_NAME}"
  case $? in
  0) git_update_from_origin "${BRANCH_NAME}" ;;
  2)
    # First start in this repository. feature and release start from origin/develop, so push it right away.
    git_flow_create "${BRANCH_DEFAULT}"
    git_push_branch "${BRANCH_NAME}"
    ;;
  *) setExit ;;
  esac

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Taking in the commits of the default branch
  # --------------------------------------------------------------------------------------------------------------------

  echo "🔀 Step 3 : Merging commits that only ${BRANCH_DEFAULT} has into ${BRANCH_NAME}..."
  echo

  if git merge-base --is-ancestor "refs/remotes/origin/${BRANCH_DEFAULT}" HEAD; then
    echo "✅ Nothing to merge"
  elif [ -n "$(git for-each-ref --contains "refs/remotes/origin/${BRANCH_DEFAULT}" --format='%(refname)' "refs/remotes/origin/release/")" ]; then
    # A hotfix finished while a release is open was merged back into that release.
    echo "ℹ️ The open release branch has those commits. release/finish.sh merges them into ${BRANCH_NAME}."
  elif git_check_overwrite "HEAD...refs/remotes/origin/${BRANCH_DEFAULT}" \
    && git -c merge.directoryRenames=false merge --ff --no-overwrite-ignore -m "chore: merge ${BRANCH_DEFAULT} into ${BRANCH_NAME}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    echo "✅ Merged. develop/stop.sh pushes it to origin."
  else
    if git rev-parse --verify --quiet MERGE_HEAD >/dev/null; then
      git merge --abort
    fi
    echo "❌ ERROR: The merge failed and was aborted. ${BRANCH_NAME} is unchanged. If it is a conflict, resolve it manually :"
    echo "   git merge -m \"chore: merge ${BRANCH_DEFAULT} into ${BRANCH_NAME}\" origin/${BRANCH_DEFAULT}"
    echo "   → fix → git add -u → git commit → ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi
  echo

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Ready
  # --------------------------------------------------------------------------------------------------------------------

  git_sync_branch "${BRANCH_DEFAULT}"
  git_flow_show_branches

  echo "✨ Step 4 : Ready to work on [ ${BRANCH_NAME} ]"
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
