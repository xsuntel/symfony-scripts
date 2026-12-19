#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Start
# ----------------------------------------------------------------------------------------------------------------------
# Merge yesterday's develop into the default branch, open a fresh develop.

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

if [ -f "${PROJECT_PATH}/scripts/_abstract.sh" ]; then
  source "${PROJECT_PATH}/scripts/_abstract.sh"
else
  echo "Please check a file : ./scripts/_abstract.sh"; exit 1
fi

# >>>> Git - Branch ( git_switch_branch )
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
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Utility

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  BRANCH_NAME="develop"

  echo ">>>> Git - Project"
  echo

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "❌ ERROR: Not a git work tree : ${PROJECT_PATH}"
    setExit
  fi

  # Start from develop so uncommitted work lands there and the stop.sh hint below applies as-is.
  git_switch_branch "${BRANCH_NAME}"
  case $? in
  0) ;;
  2) echo "ℹ️ '${BRANCH_NAME}' will be created in Step 4." && echo ;;
  *) setExit ;;
  esac

  # Switching branches would carry uncommitted work onto the default branch.
  if [ -n "$(git status --porcelain)" ]; then
    echo "❌ ERROR: There are uncommitted changes. Save them first :"
    echo "   ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Fetch
  # --------------------------------------------------------------------------------------------------------------------

  echo "🔍 Step 1 : Fetching from remote..."
  echo

  if ! git fetch origin --prune; then
    echo "❌ ERROR: Failed to fetch from origin"
    setExit
  fi
  echo

  # origin/HEAD is the remote's default branch; init.defaultBranch only governs `git init`.
  BRANCH_DEFAULT=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  BRANCH_DEFAULT="${BRANCH_DEFAULT#origin/}"
  if [ -z "${BRANCH_DEFAULT}" ]; then
    BRANCH_DEFAULT=$(git config --get init.defaultBranch || echo "main")
  fi

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Pull
  # --------------------------------------------------------------------------------------------------------------------

  echo "🔄 Step 2 : Updating ${BRANCH_DEFAULT}..."
  echo

  if ! git checkout "${BRANCH_DEFAULT}" || ! git pull origin "${BRANCH_DEFAULT}"; then
    echo "❌ ERROR: Failed to update ${BRANCH_DEFAULT}"
    setExit
  fi
  echo

  # A local develop with commits that are neither on origin nor in the default branch was never pushed.
  # Check before anything is merged or deleted.
  if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}" \
    && ! git merge-base --is-ancestor "${BRANCH_NAME}" HEAD \
    && ! { git rev-parse --verify --quiet "origin/${BRANCH_NAME}" >/dev/null \
           && git merge-base --is-ancestor "${BRANCH_NAME}" "origin/${BRANCH_NAME}"; }; then
    echo "❌ ERROR: Local '${BRANCH_NAME}' has commits that were never pushed. Push them first :"
    echo "   ./scripts/utility/git/branch/develop/stop.sh  # switches to ${BRANCH_NAME} by itself"
    setExit
  fi

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Merge
  # --------------------------------------------------------------------------------------------------------------------

  if git rev-parse --verify --quiet "origin/${BRANCH_NAME}" >/dev/null; then
    echo "🔀 Step 3: Merging previous work (origin/${BRANCH_NAME}) into ${BRANCH_DEFAULT}..."
    echo

    # No merge base means the default branch was reset by main/clear.sh after this develop was pushed.
    if ! git merge-base HEAD "origin/${BRANCH_NAME}" >/dev/null; then
      echo "❌ ERROR: '${BRANCH_DEFAULT}' and 'origin/${BRANCH_NAME}' share no history (was '${BRANCH_DEFAULT}' reset?)."
      echo "   Keep the work : cherry-pick its commits onto ${BRANCH_DEFAULT}"
      echo "   Drop the work : git push origin --delete ${BRANCH_NAME}"
      setExit
    fi

    if git merge "origin/${BRANCH_NAME}" --no-edit; then
      echo "✅ Merge Success"
    else
      git merge --abort
      echo "⚠️ ERROR: Conflict detected. The merge was aborted and ${BRANCH_DEFAULT} is unchanged."
      echo "   Resolve manually : git merge origin/${BRANCH_NAME} → fix → git commit → git push origin ${BRANCH_DEFAULT}"
      echo "   Then run this script again."
      setExit
    fi

    if ! git push origin "${BRANCH_DEFAULT}"; then
      echo "❌ ERROR: Failed to push ${BRANCH_DEFAULT}. origin/${BRANCH_NAME} was kept."
      setExit
    fi
    echo

    echo "🗑️ Deleting processed origin/${BRANCH_NAME} branch..."
    if ! git push origin --delete "${BRANCH_NAME}"; then
      echo "❌ ERROR: Failed to delete remote branch : origin/${BRANCH_NAME}"
      setExit
    fi
    echo
  else
    echo "ℹ️ Step 3: No remote '${BRANCH_NAME}' found. Skipping merge."
    echo
  fi

  # -d refuses unmerged work; the never-pushed case was already rejected above.
  if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
    if ! git branch -d "${BRANCH_NAME}"; then
      echo "❌ ERROR: Failed to delete local branch : ${BRANCH_NAME}"
      setExit
    fi
    echo
  fi

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Develop
  # --------------------------------------------------------------------------------------------------------------------

  echo "🚀 Step 4: Creating a fresh '${BRANCH_NAME}' branch for today..."
  echo

  if ! git checkout -b "${BRANCH_NAME}"; then
    echo "❌ ERROR: Failed to create branch : ${BRANCH_NAME}"
    setExit
  fi
  echo

  echo "✨ Step 5: Ready to work on [ ${BRANCH_NAME} ]"
  echo

  # --------------------------------------------------------------------------------------------------------------------
  # Logs
  # --------------------------------------------------------------------------------------------------------------------

  echo "ℹ️ Logs"
  echo

  git log -5 --graph --date=short --pretty=format:'%C(auto)%h %Cgreen(%ad)%Creset %s %C(bold blue)<%an>%Creset%C(auto)%d%Creset'
  echo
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
