#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Main - Rebase
# ----------------------------------------------------------------------------------------------------------------------
# Rebase develop onto the default branch, then fast-forward it; linear history.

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

# >>>> Git - Branch ( git_switch_branch · git_operation_in_progress )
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

  # >>>> Git - Preflight
  # Every check and the confirmation run before any branch is switched, rebased or pushed.

  local ref

  # BRANCH_NAME is the work branch rebased onto BRANCH_DEFAULT (origin/HEAD); it is kept after the rebase.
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

  if [ "${BRANCH_NAME}" == "${BRANCH_DEFAULT}" ]; then
    echo "[ ERROR ] The work branch '${BRANCH_NAME}' is the default branch. It must be a separate branch (develop)."
    setExit
  fi

  if git_operation_in_progress; then
    setExit
  fi

  # A rebase refuses a dirty tree, and switching branches would carry uncommitted work onto the default branch.
  if [ -n "$(git status --porcelain)" ]; then
    echo "[ ERROR ] There are uncommitted changes. Save them first : ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi

  if ! git rev-parse --verify --quiet "origin/${BRANCH_DEFAULT}" >/dev/null; then
    echo "[ ERROR ] There is no remote branch : origin/${BRANCH_DEFAULT}"
    setExit
  fi

  # The rebase source is origin/develop — what every machine sees — not the local branch.
  BRANCH_NAME_REMOTE_SHA=$(git rev-parse --verify --quiet "origin/${BRANCH_NAME}")
  if [ -z "${BRANCH_NAME_REMOTE_SHA}" ]; then
    echo "[ ERROR ] There is no remote branch : origin/${BRANCH_NAME}"
    echo "          Push the work first : ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi

  # Local branches may only lag behind origin : local-only commits would be lost when develop is
  # rewritten, or pushed along unseen with the default branch.
  for ref in "${BRANCH_DEFAULT}" "${BRANCH_NAME}"; do
    if git show-ref --verify --quiet "refs/heads/${ref}" && ! git merge-base --is-ancestor "${ref}" "origin/${ref}"; then
      echo "[ ERROR ] Local '${ref}' has commits that are not on 'origin/${ref}'."
      if [ "${ref}" == "${BRANCH_NAME}" ]; then
        echo "          Push them first : ./scripts/utility/git/branch/develop/stop.sh"
      else
        echo "          Push them (git push origin ${ref}) or drop them (git reset --hard origin/${ref}) first."
      fi
      setExit
    fi
  done

  # No merge base means the default branch was reset by main/clear.sh after this develop was pushed;
  # a rebase would then replay the whole old history onto it.
  if ! git merge-base "origin/${BRANCH_DEFAULT}" "origin/${BRANCH_NAME}" >/dev/null; then
    echo "[ ERROR ] 'origin/${BRANCH_DEFAULT}' and 'origin/${BRANCH_NAME}' share no history (was '${BRANCH_DEFAULT}' reset?)."
    echo "          Keep the work : cherry-pick its commits onto ${BRANCH_DEFAULT}"
    echo "          Drop the work : git push origin --delete ${BRANCH_NAME}"
    setExit
  fi

  if git merge-base --is-ancestor "origin/${BRANCH_NAME}" "origin/${BRANCH_DEFAULT}"; then
    echo "ℹ️ 'origin/${BRANCH_NAME}' is already in '${BRANCH_DEFAULT}'. Nothing to rebase."
    setEnd
  fi

  echo ">>>> Commits to rebase ( origin/${BRANCH_DEFAULT}..origin/${BRANCH_NAME} )"
  echo
  git --no-pager log --oneline --no-decorate "origin/${BRANCH_DEFAULT}..origin/${BRANCH_NAME}"
  echo

  echo "⚠️  This rebases '${BRANCH_NAME}' onto 'origin/${BRANCH_DEFAULT}', fast-forwards '${BRANCH_DEFAULT}' to it,"
  echo "   and pushes both in one atomic push. '${BRANCH_NAME}' is kept on both sides."
  # Already on top of the default branch : the rebase is a no-op and nothing is rewritten.
  if ! git merge-base --is-ancestor "origin/${BRANCH_DEFAULT}" "origin/${BRANCH_NAME}"; then
    echo
    echo "   '${BRANCH_NAME}' history is rewritten (pushed with --force-with-lease). On every other machine, run :"
    echo "   git fetch origin && git switch ${BRANCH_NAME} && git reset --hard origin/${BRANCH_NAME}"
  fi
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

  # BRANCH_DEFAULT · BRANCH_NAME · BRANCH_NAME_REMOTE_SHA come from setProject.

  # 1. Switch to develop and bring it up to origin (local is behind or equal — verified in setProject)
  git_switch_branch "${BRANCH_NAME}" || setExit

  if ! git merge --ff-only "origin/${BRANCH_NAME}"; then
    echo "[ ERROR ] Failed to fast-forward ${BRANCH_NAME} to origin/${BRANCH_NAME}"
    setExit
  fi
  echo

  # 2. Rebase — git skips commits whose changes are already in the default branch; merge commits are linearized
  if git rebase "origin/${BRANCH_DEFAULT}"; then
    echo "✔ Rebased ${BRANCH_NAME} onto origin/${BRANCH_DEFAULT}"
  else
    git rebase --abort 2>/dev/null
    echo "[ ERROR ] Conflict detected. The rebase was aborted and '${BRANCH_NAME}' is unchanged."
    echo "          Resolve manually : git rebase origin/${BRANCH_DEFAULT} → fix → git add → git rebase --continue"
    echo "          → git push --force-with-lease origin ${BRANCH_NAME} → run this script again"
    setExit
  fi
  echo

  # 3. Fast-forward the default branch to the rebased develop — --ff-only can never create a merge commit
  git_switch_branch "${BRANCH_DEFAULT}" || setExit

  if ! git merge --ff-only "origin/${BRANCH_DEFAULT}" || ! git merge --ff-only "${BRANCH_NAME}"; then
    echo "[ ERROR ] Failed to fast-forward ${BRANCH_DEFAULT} to ${BRANCH_NAME}"
    setExit
  fi
  echo "✔ Fast-forwarded ${BRANCH_DEFAULT} to ${BRANCH_NAME}"
  echo

  # 4. Push both or neither — develop under a lease on the SHA fetched in setProject,
  #    the default branch as a plain fast-forward (the lease names develop alone, so main is never forced)
  echo ">>>> Pushing to remote origin ${BRANCH_NAME} · ${BRANCH_DEFAULT} (atomic)..."
  if ! git push --atomic --force-with-lease="${BRANCH_NAME}:${BRANCH_NAME_REMOTE_SHA}" origin "${BRANCH_NAME}" "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Push rejected. Neither branch was changed on origin."
    echo "          Restore the local branches and run again :"
    echo "          git reset --hard origin/${BRANCH_DEFAULT} && git switch ${BRANCH_NAME} && git reset --hard origin/${BRANCH_NAME}"
    setExit
  fi
  echo

  # 5. Return to develop — it now equals the default branch
  git_switch_branch "${BRANCH_NAME}" || setExit

  echo "✨ Ready to keep working on [ ${BRANCH_NAME} ]"
  echo

  # 6. Show logs
  echo ">>>> Git Log - ${BRANCH_DEFAULT} (Latest 5)"
  git --no-pager log -5 --graph --date=short --pretty=format:'%C(auto)%h %Cgreen(%ad)%Creset %s %C(bold blue)<%an>%Creset%C(auto)%d%Creset' "${BRANCH_DEFAULT}"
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
