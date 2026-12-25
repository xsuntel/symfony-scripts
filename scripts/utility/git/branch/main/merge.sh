#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Main - Merge
# ----------------------------------------------------------------------------------------------------------------------
# Merge develop into the default branch with a merge commit; no version tag.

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

  # Merge and push only after every check and the confirmation. The merge uses origin/develop, which every machine shares, not the local branch.
  git_check_repository
  git_check_clean
  git_fetch_origin

  # Merging develop directly while a version is being prepared would ship commits that version never checked.
  git_flow_refuse_open release hotfix
  git_check_pushed "${BRANCH_DEFAULT}"
  git_flow_check_develop

  if git merge-base --is-ancestor "refs/remotes/origin/${BRANCH_DEVELOP}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    echo "ℹ️ 'origin/${BRANCH_DEVELOP}' is already in '${BRANCH_DEFAULT}'. Nothing to merge."
    setEnd
  fi

  # With every commit of the default branch in develop, the merge cannot conflict. Conflicts are resolved on develop beforehand.
  git_flow_check_develop_has_default
  git_check_overwrite "refs/remotes/origin/${BRANCH_DEFAULT}" "refs/remotes/origin/${BRANCH_DEVELOP}"

  echo ">>>> Commits to merge ( origin/${BRANCH_DEFAULT}..origin/${BRANCH_DEVELOP} )"
  echo
  git_show_commits "refs/remotes/origin/${BRANCH_DEFAULT}..refs/remotes/origin/${BRANCH_DEVELOP}"

  echo "⚠️  This merges 'origin/${BRANCH_DEVELOP}' into '${BRANCH_DEFAULT}' with a merge commit, moves '${BRANCH_DEVELOP}' to that commit too,"
  echo "   and pushes both at once (no force). Both branches are kept."
  echo "   No version tag is added. To release with a version : ./scripts/utility/git/branch/release/start.sh"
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

  # 1. Merge. --no-ff keeps a merge commit even when a fast-forward is possible, to record when the work was integrated
  if ! git_merge_detached "refs/remotes/origin/${BRANCH_DEFAULT}" "refs/remotes/origin/${BRANCH_DEVELOP}" \
    "chore: merge ${BRANCH_DEVELOP} into ${BRANCH_DEFAULT}" --no-ff; then
    echo "❌ ERROR: The merge failed and was aborted. No branch was changed. Fix the cause in the Git message above, then run this script again."
    setExit
  fi
  echo

  # 2. Push both branches at once. Without moving develop too, main would have a commit of its own and the next merge would be refused
  git_flow_push "${MERGED_SHA}:refs/heads/${BRANCH_DEFAULT}" "${MERGED_SHA}:refs/heads/${BRANCH_DEVELOP}" || setExit

  # 3. Update the local branches and return to develop
  git_sync_branch "${BRANCH_DEFAULT}"
  git_sync_branch "${BRANCH_DEVELOP}"
  git_leave_on "${BRANCH_DEVELOP}"

  echo "✨ Merged ${BRANCH_DEVELOP} into ${BRANCH_DEFAULT}. Ready to keep working on [ ${BRANCH_DEVELOP} ]"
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
