#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Stop
# ----------------------------------------------------------------------------------------------------------------------
# Commit work in progress and push develop.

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

  TODAY=$(date "+%Y-%m-%d")
  BRANCH_NAME="develop"
  COMMIT_MESSAGE="chore: save work in progress from ${HOSTNAME} (${TODAY})"

  echo ">>>> Git - Project"
  echo

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "❌ ERROR: Not a git work tree : ${PROJECT_PATH}"
    setExit
  fi

  # Committing on any other branch would land work-in-progress on it (e.g. the default branch),
  # so move to develop first; uncommitted changes come along.
  git_switch_branch "${BRANCH_NAME}"
  case $? in
  0) ;;
  2)
    echo "❌ ERROR: There is no '${BRANCH_NAME}' to save to. Start the day first :"
    echo "   ./scripts/utility/git/branch/develop/start.sh"
    setExit
    ;;
  *) setExit ;;
  esac

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Commit
  # --------------------------------------------------------------------------------------------------------------------

  if [ -n "$(git status --porcelain)" ]; then
    echo "📦 Saving changes to ${BRANCH_NAME}..."
    echo

    if ! git add -A || ! git commit -m "${COMMIT_MESSAGE}"; then
      echo "❌ ERROR: Commit failed"
      setExit
    fi
    echo
  else
    echo "✅ No changes to commit. Pushing any commits that are not on origin yet."
    echo
  fi

  # --------------------------------------------------------------------------------------------------------------------
  # Branch - Push
  # --------------------------------------------------------------------------------------------------------------------

  # Fast-forward only: a forced push would overwrite develop pushed from another machine.
  if ! git push -u origin "${BRANCH_NAME}"; then
    echo "❌ ERROR: Push rejected — origin/${BRANCH_NAME} has commits from another machine."
    echo "   git pull --rebase origin ${BRANCH_NAME}  # then run this script again"
    setExit
  fi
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
