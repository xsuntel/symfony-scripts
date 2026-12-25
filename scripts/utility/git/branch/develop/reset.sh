#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Develop - Reset
# ----------------------------------------------------------------------------------------------------------------------
# Move a merged develop to the default branch. It is neither deleted nor created.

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
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME} - Git - Preflight"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # Sets the values used by setUtility :
  #   BRANCH_NAME       - the branch to move (develop); the default branch when origin has no develop
  #   BRANCH_SHA        - where to move it (origin's default branch)
  #   BRANCH_REMOTE_SHA - tip of origin/develop at fetch time; nothing is pushed when it equals BRANCH_SHA
  #   BRANCH_BACKUPS    - refs to back up because they share no history
  local ref
  BRANCH_NAME="${BRANCH_DEVELOP}"
  BRANCH_BACKUPS=()

  git_check_repository
  git_check_clean
  git_fetch_origin

  BRANCH_SHA=$(git rev-parse "refs/remotes/origin/${BRANCH_DEFAULT}")
  BRANCH_REMOTE_SHA=$(git rev-parse --verify --quiet "refs/remotes/origin/${BRANCH_NAME}")

  # The local and the origin develop must each be one of :
  #   merged    - fully contained in origin's default branch, so nothing is lost
  #   unrelated - no common ancestor (older than a main/clear.sh reset); it cannot be merged, so it is backed up and moved
  for ref in "refs/heads/${BRANCH_NAME}" "refs/remotes/origin/${BRANCH_NAME}"; do
    if ! git show-ref --verify --quiet "${ref}" || git merge-base --is-ancestor "${ref}" "${BRANCH_SHA}"; then
      continue
    fi
    if git merge-base "${ref}" "${BRANCH_SHA}" >/dev/null; then
      echo "❌ ERROR: '${ref#refs/}' has commits that 'origin/${BRANCH_DEFAULT}' does not have (up to 10 shown) :"
      git --no-pager log --oneline --no-decorate --max-count=10 "${BRANCH_SHA}..${ref}"
      echo "   Bring them into '${BRANCH_DEFAULT}' first, then run this script again :"
      echo "   Release them with a version : ./scripts/utility/git/branch/release/start.sh"
      echo "   Merge them without a version : ./scripts/utility/git/branch/main/merge.sh"
      setExit
    fi
    BRANCH_BACKUPS+=("${ref}")
  done

  # When another machine ran the reset, the local default branch is old history too. Back it up and move it as well.
  if git show-ref --verify --quiet "refs/heads/${BRANCH_DEFAULT}" && ! git merge-base "refs/heads/${BRANCH_DEFAULT}" "${BRANCH_SHA}" >/dev/null; then
    BRANCH_BACKUPS+=("refs/heads/${BRANCH_DEFAULT}")
  else
    git_check_pushed "${BRANCH_DEFAULT}"
  fi

  # Whether the repository uses develop is decided by origin. When origin has none, a local leftover is not pushed either:
  # only the branches on this machine are aligned.
  if [ -z "${BRANCH_REMOTE_SHA}" ]; then
    BRANCH_NAME="${BRANCH_DEFAULT}"
    BRANCH_REMOTE_SHA="${BRANCH_SHA}"
  fi

  if [ "${#BRANCH_BACKUPS[@]}" -eq 0 ] && [ "${BRANCH_REMOTE_SHA}" == "${BRANCH_SHA}" ] \
    && [ "$(git rev-parse --verify --quiet "refs/heads/${BRANCH_NAME}")" == "${BRANCH_SHA}" ] \
    && [ "$(git rev-parse --verify --quiet "refs/heads/${BRANCH_DEVELOP}" || echo "${BRANCH_SHA}")" == "${BRANCH_SHA}" ]; then
    echo "ℹ️ '${BRANCH_NAME}' (local and origin) is already the same as 'origin/${BRANCH_DEFAULT}'. Nothing to change."
    setEnd
  fi

  # A branch that another work tree uses cannot be moved. Stop before anything changes, so that the run does not end with only origin moved.
  if [ -n "$(git_worktree_of "${BRANCH_NAME}")" ]; then
    echo "❌ ERROR: '${BRANCH_NAME}' cannot be moved because another work tree uses it. Run this in that folder : $(git_worktree_of "${BRANCH_NAME}")"
    setExit
  fi

  git_check_overwrite "${BRANCH_SHA}"
  git_show_unrelated "${BRANCH_BACKUPS[@]}"

  if [ "${BRANCH_NAME}" == "${BRANCH_DEFAULT}" ]; then
    echo "⚠️  This cleans local artifacts (scripts/_project.sh) and moves '${BRANCH_NAME}' on this machine"
    echo "   to 'origin/${BRANCH_DEFAULT}' (${BRANCH_SHA:0:9}). origin is not changed."
    echo "   origin has no '${BRANCH_DEVELOP}', so it is not created. One that is left on this machine is moved along."
  else
    echo "⚠️  This cleans local artifacts (scripts/_project.sh) and moves '${BRANCH_NAME}' (local and origin)"
    echo "   to 'origin/${BRANCH_DEFAULT}' (${BRANCH_SHA:0:9}). It is not deleted."
    echo "   The history of '${BRANCH_DEFAULT}' is not changed."
  fi
  echo
  git_confirm

  # >>>> Directory
  # After the confirmation, so a failed check or `exit` leaves the work tree untouched.
  if [ -f "${PROJECT_PATH}/scripts/_project.sh" ]; then
    source "${PROJECT_PATH}/scripts/_project.sh"
  else
    echo "Please check a file : ./scripts/_project.sh"; setExit
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # All BRANCH_* values come from setProject.
  local ref

  # 1. Back up the branches that share no history
  for ref in "${BRANCH_BACKUPS[@]}"; do
    git_backup_ref "${ref}" "${ref##*/}"
  done

  # 2. Move origin first. If another machine pushed after the fetch, the lease refuses it and the local branch stays
  if [ "${BRANCH_REMOTE_SHA}" != "${BRANCH_SHA}" ]; then
    if ! git push --no-follow-tags --force-with-lease="${BRANCH_NAME}:${BRANCH_REMOTE_SHA}" origin "${BRANCH_SHA}:refs/heads/${BRANCH_NAME}"; then
      echo "❌ ERROR: Push rejected. origin and the local branches are unchanged."
      echo "   If Git says 'stale info', another machine has just pushed to it. Run again to check those commits too."
      setExit
    fi
    echo "✔ Moved origin/${BRANCH_NAME}"
    echo
  fi

  # 3. Move the local branches. The work tree is clean (checked in setProject) and the old history is backed up above
  if ! git switch --quiet --no-overwrite-ignore --detach "${BRANCH_SHA}"; then
    echo "❌ ERROR: Failed to move the work tree on this machine. The local branches are unchanged. Fix the cause in the Git message above, then run this script again."
    setExit
  fi
  for ref in "${BRANCH_DEVELOP}" "${BRANCH_DEFAULT}"; do
    if [ "${ref}" == "${BRANCH_NAME}" ] || git show-ref --verify --quiet "refs/heads/${ref}"; then
      git_move_branch "${ref}" "${BRANCH_SHA}"
    fi
  done
  git_leave_on "${BRANCH_NAME}"

  echo "✨ [ ${BRANCH_NAME} ] is now the same as origin/${BRANCH_DEFAULT}"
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
