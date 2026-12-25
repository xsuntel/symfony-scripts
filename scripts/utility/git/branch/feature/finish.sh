#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Feature - Finish
# ----------------------------------------------------------------------------------------------------------------------
# Merge the feature into develop with a merge commit and delete the branch.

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

  # Merge and push only after every check and the confirmation. BRANCH_MERGED is yes when it is already merged and only the branch has to go.

  git_check_repository
  git_check_clean
  git_fetch_origin
  git_flow_select "feature" "$(git_flow_list "feature")"
  git_flow_check_branch
  git_flow_check_develop

  if git merge-base --is-ancestor "${BRANCH_SHA}" "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    BRANCH_MERGED="yes"
    git_check_overwrite "refs/remotes/origin/${BRANCH_DEVELOP}"
    echo "ℹ️ Every commit of '${BRANCH_NAME}' is already in '${BRANCH_DEVELOP}'."
    echo
    echo "⚠️  This deletes '${BRANCH_NAME}' (local and origin). There is nothing to merge or push."
  else
    BRANCH_MERGED="no"
    git_flow_check_deleted
    git_check_overwrite "refs/remotes/origin/${BRANCH_DEVELOP}" "refs/remotes/origin/${BRANCH_DEVELOP}...${BRANCH_SHA}"
    echo ">>>> Commits to merge ( origin/${BRANCH_DEVELOP}..${BRANCH_NAME} )"
    echo
    git_show_commits "refs/remotes/origin/${BRANCH_DEVELOP}..${BRANCH_SHA}"
    echo "⚠️  This merges '${BRANCH_NAME}' into '${BRANCH_DEVELOP}' with a merge commit, pushes it to origin (no force),"
    echo "   and deletes '${BRANCH_NAME}' (local and origin). '${BRANCH_DEFAULT}' is not changed."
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

  # BRANCH_NAME · BRANCH_SHA · BRANCH_REMOTE_SHA · BRANCH_MERGED come from setProject.
  local PUSH_REFS=()

  if [ "${BRANCH_MERGED}" == "no" ]; then
    echo "🔀 Step 1 : Merging ${BRANCH_NAME} into ${BRANCH_DEVELOP}..."
    echo

    # --no-ff keeps a merge commit even when a fast-forward is possible : the commits of a feature stay grouped and can be reverted at once.
    if ! git_merge_detached "refs/remotes/origin/${BRANCH_DEVELOP}" "${BRANCH_SHA}" "chore: merge ${BRANCH_NAME} into ${BRANCH_DEVELOP}" --no-ff; then
      echo "❌ ERROR: The merge failed and was aborted. No branch was changed. If it is a conflict, resolve and check it on the feature branch, then run again :"
      echo "   git switch ${BRANCH_NAME} && git merge -m \"chore: merge ${BRANCH_DEVELOP} into ${BRANCH_NAME}\" origin/${BRANCH_DEVELOP}"
      echo "   → fix → git add -u → git commit → ./scripts/utility/git/branch/feature/stop.sh"
      setExit
    fi
    PUSH_REFS=("${MERGED_SHA}:refs/heads/${BRANCH_DEVELOP}")
    echo
  fi

  echo "🚀 Step 2 : Pushing the merge and the branch deletion at once (atomic)..."
  echo
  git_flow_push "${PUSH_REFS[@]}" || setExit

  echo "🧹 Step 3 : Cleaning up the local branches..."
  echo
  git_flow_close

  echo "✨ [ ${BRANCH_NAME} ] is now in ${BRANCH_DEVELOP}"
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
