#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Base - Utility - Git - Branch ( sourced : make sure the work tree is on a given branch )
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_operation_in_progress && setExit
# Return : 0 - a merge · cherry-pick · revert · rebase · bisect is in progress; the state is printed
#          1 - nothing in progress
git_operation_in_progress() {
  local GIT_STATE

  for GIT_STATE in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply BISECT_LOG; do
    if [ -e "$(git rev-parse --git-path "${GIT_STATE}")" ]; then
      echo "❌ ERROR: A git operation is in progress (${GIT_STATE}). Finish or abort it first."
      return 0
    fi
  done
  return 1
}

# Usage  : git_switch_branch "develop"
# Return : 0 - on the branch (already there, or switched)
#          1 - cannot switch safely; the reason is printed and nothing was changed
#          2 - the branch exists neither locally nor on origin; the caller decides what that means
git_switch_branch() {
  local TARGET_BRANCH="$1"
  local CURRENT_BRANCH

  if [ -z "${TARGET_BRANCH}" ] || ! git check-ref-format --branch "${TARGET_BRANCH}" >/dev/null 2>&1; then
    echo "❌ ERROR: Invalid branch name : '${TARGET_BRANCH}'"
    return 1
  fi

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "❌ ERROR: Not a git work tree : ${PWD}"
    return 1
  fi

  # Empty on a detached HEAD, which is treated as "not on the branch".
  CURRENT_BRANCH=$(git symbolic-ref --quiet --short HEAD 2>/dev/null)

  if [ "${CURRENT_BRANCH}" == "${TARGET_BRANCH}" ]; then
    echo "✅ Current branch : ${TARGET_BRANCH}"
    echo
    return 0
  fi

  # Switching away mid-operation would leave it half-applied on the other branch.
  if git_operation_in_progress; then
    return 1
  fi

  echo "⚠️ Current branch is '${CURRENT_BRANCH:-detached HEAD}', not '${TARGET_BRANCH}'. Switching to '${TARGET_BRANCH}'..."

  # git carries uncommitted changes along, and refuses without touching anything if they would be overwritten.
  if [ -n "$(git status --porcelain)" ]; then
    echo "ℹ️ Uncommitted changes will be carried over to '${TARGET_BRANCH}'."
  fi

  # `git switch` instead of `git checkout`: a file named like the branch cannot turn it into a path restore.
  if git show-ref --verify --quiet "refs/heads/${TARGET_BRANCH}"; then
    if ! git switch "${TARGET_BRANCH}"; then
      echo "❌ ERROR: Failed to switch to '${TARGET_BRANCH}' (uncommitted changes would be overwritten?)"
      return 1
    fi
  elif git show-ref --verify --quiet "refs/remotes/origin/${TARGET_BRANCH}"; then
    if ! git switch --track -c "${TARGET_BRANCH}" "origin/${TARGET_BRANCH}"; then
      echo "❌ ERROR: Failed to create '${TARGET_BRANCH}' from 'origin/${TARGET_BRANCH}'"
      return 1
    fi
  else
    echo "ℹ️ '${TARGET_BRANCH}' exists neither locally nor on origin."
    echo
    return 2
  fi

  # Trust the resulting HEAD, not the exit status alone.
  if [ "$(git symbolic-ref --quiet --short HEAD 2>/dev/null)" != "${TARGET_BRANCH}" ]; then
    echo "❌ ERROR: HEAD is not on '${TARGET_BRANCH}' after switching"
    return 1
  fi

  echo "✅ Switched to '${TARGET_BRANCH}'"
  echo
  return 0
}
