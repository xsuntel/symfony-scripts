#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Main - Rebase
# ----------------------------------------------------------------------------------------------------------------------
# Rebase develop onto the default branch and fast-forward it; the history stays linear.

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

  # Rebase and push only after every check and the confirmation. The rebase uses origin/develop, which every machine shares, not the local branch.
  local MERGE_COUNT

  git_check_repository
  git_check_clean
  git_fetch_origin

  # Rewriting develop leaves the old commits in branches created from it, and merging them would bring the same changes in twice.
  git_flow_refuse_open feature release hotfix
  git_check_pushed "${BRANCH_DEFAULT}"
  git_flow_check_develop

  if git merge-base --is-ancestor "refs/remotes/origin/${BRANCH_DEVELOP}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    echo "ℹ️ 'origin/${BRANCH_DEVELOP}' is already in '${BRANCH_DEFAULT}'. Nothing to rebase."
    setEnd
  fi

  # With every commit of the default branch in develop, the rebase result can be checked to have the same files as develop has now.
  git_flow_check_develop_has_default
  git_check_overwrite "refs/remotes/origin/${BRANCH_DEFAULT}" "refs/remotes/origin/${BRANCH_DEFAULT}..refs/remotes/origin/${BRANCH_DEVELOP}"

  echo ">>>> Commits to rebase ( origin/${BRANCH_DEFAULT}..origin/${BRANCH_DEVELOP} )"
  echo
  git_show_commits "refs/remotes/origin/${BRANCH_DEFAULT}..refs/remotes/origin/${BRANCH_DEVELOP}"

  echo "⚠️  This rebases '${BRANCH_DEVELOP}' onto 'origin/${BRANCH_DEFAULT}', fast-forwards '${BRANCH_DEFAULT}' to it,"
  echo "   and pushes both at once. Both branches are kept."

  # Without merge commits develop already sits in one line on top of the default branch and is not rewritten. Only otherwise tell what to do on other machines.
  MERGE_COUNT=$(git rev-list --merges --count "refs/remotes/origin/${BRANCH_DEFAULT}..refs/remotes/origin/${BRANCH_DEVELOP}")
  if [ "${MERGE_COUNT}" -gt 0 ]; then
    echo "   ${MERGE_COUNT} merge commit(s) disappear and their commits are laid out in one line. To keep the history grouped by feature, use main/merge.sh."
    echo
    echo "   '${BRANCH_DEVELOP}' history is rewritten (pushed with --force-with-lease). On every other machine, run develop/start.sh; it prints the command that updates it."
  fi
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

  # The commit shown in setProject. If origin/develop moved meanwhile, the lease refuses the push.
  local DEVELOP_SHA
  local REBASE_OPTIONS=()
  DEVELOP_SHA=$(git rev-parse "refs/remotes/origin/${BRANCH_DEVELOP}")

  # Dropping only the merge commit leaves the others as they are, so the old merge on another machine looks like an unpushed commit and comes back. Recreate them all.
  if [ "$(git rev-list --merges --count "refs/remotes/origin/${BRANCH_DEFAULT}..${DEVELOP_SHA}")" -gt 0 ]; then
    REBASE_OPTIONS=(--no-ff)
  fi

  # 1. Rebase on a detached HEAD. git skips changes that the default branch already has. Three settings are fixed so that user config cannot change the result.
  #    rebase.updateRefs - would move the local develop before the push / rebase.rebaseMerges - would keep the merge commits
  #    merge.directoryRenames - off for the same reason as in git_merge_detached
  BRANCH_START=$(git_current_branch || git rev-parse HEAD)
  if ! git switch --quiet --no-overwrite-ignore --detach "${DEVELOP_SHA}" \
    || ! git -c rebase.updateRefs=false -c rebase.rebaseMerges=false -c merge.directoryRenames=false rebase "${REBASE_OPTIONS[@]}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    git rebase --abort 2>/dev/null
    git_return_to_start
    echo "❌ ERROR: The rebase failed and was aborted. No branch was changed. If it is a conflict, combine them with a merge commit instead :"
    echo "   ./scripts/utility/git/branch/main/merge.sh"
    setExit
  fi
  MERGED_SHA=$(git rev-parse HEAD)

  # A rebase silently drops what was edited while merging. If any file differs, do not push.
  if [ "$(git rev-parse "${MERGED_SHA}^{tree}")" != "$(git rev-parse "${DEVELOP_SHA}^{tree}")" ]; then
    git_return_to_start
    echo "❌ ERROR: Aborted, because rebasing drops what was edited while merging and changes the files. No branch was changed. Combine them with a merge commit :"
    echo "   ./scripts/utility/git/branch/main/merge.sh"
    setExit
  fi
  echo

  # 2. Push both or neither. develop is overwritten only while it is the commit read above,
  #    and the default branch is a plain fast-forward (the lease names develop only, so the default branch is never forced)
  if ! git push --atomic --no-follow-tags --force-with-lease="${BRANCH_DEVELOP}:${DEVELOP_SHA}" origin \
    "${MERGED_SHA}:refs/heads/${BRANCH_DEVELOP}" "${MERGED_SHA}:refs/heads/${BRANCH_DEFAULT}"; then
    git_return_to_start
    echo "❌ ERROR: Push rejected. origin and the local branches are unchanged."
    echo "   If Git says 'stale info' or 'fetch first', another machine has pushed meanwhile. Run this script again."
    setExit
  fi
  echo

  # 3. Update the local branches and return to develop. setProject checked that every commit of the local develop was on origin
  git_sync_branch "${BRANCH_DEFAULT}"
  git_move_branch "${BRANCH_DEVELOP}" "${MERGED_SHA}"
  git_leave_on "${BRANCH_DEVELOP}"

  echo "✨ Rebased ${BRANCH_DEVELOP} onto ${BRANCH_DEFAULT}. Ready to keep working on [ ${BRANCH_DEVELOP} ]"
  echo

  git_show_log "${BRANCH_DEFAULT}"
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
