#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Reset
# ----------------------------------------------------------------------------------------------------------------------
# Delete the merged develop branch; the default branch is not touched.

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
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME} - Git - Preflight"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Directory
  if [ -f "${PROJECT_PATH}/scripts/_project.sh" ]; then
    source "${PROJECT_PATH}/scripts/_project.sh"
  else
    echo "Please check a file : ./scripts/_project.sh"; exit 1
  fi

  # >>>> Git - Preflight
  BRANCH_NAME="develop"

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "[ ERROR ] Not a git work tree : ${PROJECT_PATH}"
    setExit
  fi

  if ! git remote get-url origin >/dev/null 2>&1; then
    echo "[ ERROR ] There is no remote : origin"
    setExit
  fi

  if ! git fetch origin --prune; then
    echo "[ ERROR ] Failed to fetch from origin"
    setExit
  fi

  # origin/HEAD is the remote's default branch; init.defaultBranch only governs `git init`.
  BRANCH_DEFAULT=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  BRANCH_DEFAULT="${BRANCH_DEFAULT#origin/}"
  if [ -z "${BRANCH_DEFAULT}" ]; then
    BRANCH_DEFAULT=$(git config --get init.defaultBranch || echo "main")
  fi

  # After the fetch so origin/develop is current; uncommitted work then stops below on develop, where stop.sh applies.
  git_switch_branch "${BRANCH_NAME}"
  case $? in
  0) ;;
  2) echo "ℹ️ No '${BRANCH_NAME}' to delete. Continuing on the current branch." && echo ;;
  *) setExit ;;
  esac

  # Switching to the default branch would carry uncommitted work away from develop.
  if [ -n "$(git status --porcelain)" ]; then
    echo "[ ERROR ] There are uncommitted changes. Save them first : ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi

  if ! git rev-parse --verify --quiet "origin/${BRANCH_DEFAULT}" >/dev/null; then
    echo "[ ERROR ] There is no remote branch : origin/${BRANCH_DEFAULT}"
    setExit
  fi

  # Only delete develop once everything on it is already in origin's default branch.
  for ref in "${BRANCH_NAME}" "origin/${BRANCH_NAME}"; do
    if git rev-parse --verify --quiet "${ref}" >/dev/null && ! git merge-base --is-ancestor "${ref}" "origin/${BRANCH_DEFAULT}"; then
      echo "[ ERROR ] '${ref}' has commits that are not in 'origin/${BRANCH_DEFAULT}'."
      echo "          Merge them first : ./scripts/utility/git/branch/develop/start.sh"
      setExit
    fi
  done

  echo "⚠️  This deletes the '${BRANCH_NAME}' branch (local and origin) and switches to '${BRANCH_DEFAULT}'."
  echo "   The history of '${BRANCH_DEFAULT}' is not changed."
  echo
  PS3="Menu: "
  select num in "continue" "exit"; do
    case "${REPLY}" in
    1)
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
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Project - Content - Git
  echo ">>>> Git - Project"
  echo

  # BRANCH_DEFAULT · BRANCH_NAME come from setGit.

  # 1. Switch to the default branch and update it
  if ! git checkout "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Failed to switch to branch : ${BRANCH_DEFAULT}"
    setExit
  fi

  if ! git pull origin "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Failed to pull : origin/${BRANCH_DEFAULT}"
    setExit
  fi
  echo "✔ Updated ${BRANCH_DEFAULT}"
  echo

  # 2. Delete develop — -d refuses if it is not merged (already verified in setGit)
  if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
    if ! git branch -d "${BRANCH_NAME}"; then
      echo "[ ERROR ] Failed to delete local branch : ${BRANCH_NAME}"
      setExit
    fi
    echo "✔ Deleted local ${BRANCH_NAME} branch"
  fi

  if git rev-parse --verify --quiet "origin/${BRANCH_NAME}" >/dev/null; then
    if ! git push origin --delete "${BRANCH_NAME}"; then
      echo "[ ERROR ] Failed to delete remote branch : origin/${BRANCH_NAME}"
      setExit
    fi
    echo "✔ Deleted origin/${BRANCH_NAME} branch"
  fi
  echo

  echo "ℹ️ The next run of ./scripts/utility/git/branch/develop/start.sh creates a fresh '${BRANCH_NAME}'."
  echo

  # 3. Show logs
  echo ">>>> Git Log (Latest 5)"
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
