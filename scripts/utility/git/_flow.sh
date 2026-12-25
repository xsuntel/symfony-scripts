#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Flow
# ----------------------------------------------------------------------------------------------------------------------
# Sourced only : names, versions, merging and cleanup of the feature · release · hotfix branches, and the check of the branches before a reset.
# Source _branch.sh first. The kind a function takes (feature · release · hotfix) is both the folder name and the branch prefix.
#
#   Kind      Starts at  Merges into                                Name
#   feature   develop    develop                                    feature/<lowercase letters, digits, hyphens>
#   release   develop    main (tag) → develop                       release/<X.Y.Z>
#   hotfix    main       main (tag) → open release, else develop    hotfix/<X.Y.Z>
#
# Version tags are v<X.Y.Z> and are pushed one by one. `git push --tags` would also push local snapshot tags (wip/*), so it is not used.
# Every push has --no-follow-tags, because each push would take local tags along on a machine where push.followTags is on.

# ----------------------------------------------------------------------------------------------------------------------
# Finding branches
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_flow_list "feature"   # prints the branch names found locally and on origin, one per line
git_flow_list() {
  git for-each-ref --format='%(refname)' "refs/heads/$1/" "refs/remotes/origin/$1/" \
    | sed -e 's#^refs/heads/##' -e 's#^refs/remotes/origin/##' | sort -u
}

# Usage  : git_flow_list_open "feature"   # after git_fetch_origin
# Skips local branches that are not on origin and are fully merged : another machine finished them and only this copy is left.
git_flow_list_open() {
  local FLOW_BRANCH
  local FLOW_TARGET="${BRANCH_DEFAULT}"

  if [ "$1" == "feature" ]; then
    FLOW_TARGET="${BRANCH_DEVELOP}"
  fi

  git_flow_list "$1" | while IFS= LC_ALL=C read -r FLOW_BRANCH; do
    if git show-ref --verify --quiet "refs/remotes/origin/${FLOW_BRANCH}" \
      || ! git merge-base --is-ancestor "refs/heads/${FLOW_BRANCH}" "refs/remotes/origin/${FLOW_TARGET}" 2>/dev/null; then
      echo "${FLOW_BRANCH}"
    fi
  done
}

# Usage  : git_flow_print "<branch list>"
git_flow_print() {
  local FLOW_BRANCH

  while IFS= LC_ALL=C read -r FLOW_BRANCH; do
    echo "   ${FLOW_BRANCH}"
  done <<< "$1"
}

# Shows the open branches and the merged ones left only on this machine. Prints nothing when there are none.
git_flow_show_branches() {
  local FLOW_KIND
  local FLOW_OPEN
  local FLOW_LEFT
  FLOW_OPEN=$(for FLOW_KIND in feature release hotfix; do git_flow_list_open "${FLOW_KIND}"; done)
  FLOW_LEFT=$(for FLOW_KIND in feature release hotfix; do git_flow_list "${FLOW_KIND}"; done | LC_ALL=C grep -vxF "${FLOW_OPEN:-/}")

  if [ -n "${FLOW_OPEN}" ]; then
    echo "ℹ️ Open branches :"
    git_flow_print "${FLOW_OPEN}"
    echo
  fi
  if [ -n "${FLOW_LEFT}" ]; then
    echo "ℹ️ Branches left only on this machine with no commits of their own (delete them with reset.sh of each folder) :"
    git_flow_print "${FLOW_LEFT}"
    echo
  fi
}

# Usage  : git_flow_refuse_open release hotfix   # ends the run if any of them is open
git_flow_refuse_open() {
  local FLOW_KIND
  local FLOW_OPEN
  FLOW_OPEN=$(for FLOW_KIND in "$@"; do git_flow_list_open "${FLOW_KIND}"; done)

  if [ -z "${FLOW_OPEN}" ]; then
    return 0
  fi

  echo "❌ ERROR: There are branches that are still open. Finish (finish.sh) or clean up (reset.sh) first :"
  git_flow_print "${FLOW_OPEN}"
  setExit
}

# Prints the branch to stay on after a branch is finished or dropped. In a repository without develop it is the default branch.
git_flow_home() {
  if git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    echo "${BRANCH_DEVELOP}"
  else
    echo "${BRANCH_DEFAULT}"
  fi
}

# Usage  : git_flow_select "feature" "<branch list>"
# Result : BRANCH_NAME holds the target : the current branch when it is in the list, otherwise the one chosen from the menu.
git_flow_select() {
  local num
  local FLOW_BRANCH
  local FLOW_BRANCHES=()

  while IFS= LC_ALL=C read -r FLOW_BRANCH; do
    if [ -n "${FLOW_BRANCH}" ]; then
      FLOW_BRANCHES+=("${FLOW_BRANCH}")
    fi
  done <<< "$2"

  if [ "${#FLOW_BRANCHES[@]}" -eq 0 ]; then
    echo "❌ ERROR: There is no $1 branch to work on. To start one : ./scripts/utility/git/branch/$1/start.sh"
    setExit
  fi

  BRANCH_NAME=$(git_current_branch)
  if [ -n "${BRANCH_NAME}" ] && echo "$2" | grep -qxF "${BRANCH_NAME}"; then
    echo "✅ Target : ${BRANCH_NAME} (current branch)"
    echo
    return 0
  fi

  BRANCH_NAME=""
  echo "Choose the target branch."
  PS3="Menu: "
  select num in "${FLOW_BRANCHES[@]}" "exit"; do
    if [ -z "${num}" ]; then
      echo "[ ERROR ] Unknown Command"
      setEnd
    elif [ "${REPLY}" -gt "${#FLOW_BRANCHES[@]}" ]; then
      echo "exit()"
      setEnd
    fi
    BRANCH_NAME="${num}"
    break
  done

  # A menu closed by the end of the input (EOF) is not a choice.
  if [ -z "${BRANCH_NAME}" ]; then
    echo
    echo "[ ERROR ] Nothing was selected. Nothing was changed."
    setExit
  fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Checks
# ----------------------------------------------------------------------------------------------------------------------

# Result : BRANCH_SHA        - the commit to merge or clean up
#          BRANCH_REMOTE_SHA - origin's tip at fetch time; the remote branch is deleted only while it is still there. Empty when absent
git_flow_check_branch() {
  local LOCAL_SHA
  LOCAL_SHA=$(git rev-parse --verify --quiet "refs/heads/${BRANCH_NAME}")
  BRANCH_REMOTE_SHA=$(git rev-parse --verify --quiet "refs/remotes/origin/${BRANCH_NAME}")

  if [ -z "${LOCAL_SHA}" ] || { [ -n "${BRANCH_REMOTE_SHA}" ] && git merge-base --is-ancestor "${LOCAL_SHA}" "${BRANCH_REMOTE_SHA}"; }; then
    BRANCH_SHA="${BRANCH_REMOTE_SHA}"
  else
    BRANCH_SHA="${LOCAL_SHA}"
  fi

  git_check_related "${BRANCH_SHA}" "${BRANCH_NAME}"

  # Merging without the commits another machine pushed and then deleting the branch would lose that work.
  if [ -n "${BRANCH_REMOTE_SHA}" ] && ! git merge-base --is-ancestor "${BRANCH_REMOTE_SHA}" "${BRANCH_SHA}"; then
    git_check_overwrite "${BRANCH_SHA}" "${BRANCH_SHA}...${BRANCH_REMOTE_SHA}"
    echo "❌ ERROR: '${BRANCH_NAME}' has diverged from origin. Each side has commits the other lacks; combine them, then run this script again :"
    git_show_sync "${BRANCH_NAME}"
    setExit
  fi
}

# Pushing a branch that was deleted on origin would bring back work that another machine finished or dropped.
# A pushed branch tracks the same name on origin, so when it tracks but origin has none, it was deleted. A branch never pushed tracks nothing.
git_flow_check_deleted() {
  if git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_NAME}" \
    || [ "$(git config --get "branch.${BRANCH_NAME}.merge")" != "refs/heads/${BRANCH_NAME}" ]; then
    return 0
  fi

  echo "❌ ERROR: '${BRANCH_NAME}' was deleted on origin (finished or dropped on another machine or on GitHub?). Nothing was pushed; your commits are kept on this machine."
  echo "   If the branch is finished, clean it up (unmerged commits stay as backup/ branches) : ./scripts/utility/git/branch/${BRANCH_NAME%%/*}/reset.sh"
  echo "   To keep using it, push it again, then run this script again :"
  echo "   git push -u origin ${BRANCH_NAME}"
  setExit
}

# origin/develop must exist and share history with the default branch, and the local develop must have no commits of its own.
git_flow_check_develop() {
  if ! git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    echo "❌ ERROR: There is no remote branch : origin/${BRANCH_DEVELOP}. Create it first :"
    # start.sh does not push a develop that this machine already has.
    if git show-ref --verify --quiet "refs/heads/${BRANCH_DEVELOP}"; then
      echo "   ./scripts/utility/git/branch/develop/stop.sh"
    else
      echo "   ./scripts/utility/git/branch/develop/start.sh"
    fi
    setExit
  fi

  git_check_related "refs/remotes/origin/${BRANCH_DEVELOP}" "origin/${BRANCH_DEVELOP}"
  git_check_pushed "${BRANCH_DEVELOP}"
}

# Releasing without the commits only the default branch has (usually a hotfix) brings the fixed bug back. Merge and check them on develop first.
git_flow_check_develop_has_default() {
  if git merge-base --is-ancestor "refs/remotes/origin/${BRANCH_DEFAULT}" "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    return 0
  fi

  echo "❌ ERROR: 'origin/${BRANCH_DEFAULT}' has commits that '${BRANCH_DEVELOP}' does not have. Merge them there and check the result first :"
  echo "   ./scripts/utility/git/branch/develop/start.sh → check → ./scripts/utility/git/branch/develop/stop.sh"
  setExit
}

# Usage  : git_flow_check_carry "<start branch of the new branch>"
# Uncommitted changes go along to the new branch only from its start branch, so the work of another branch does not mix in.
# Return : 0 - the work tree is clean / 1 - there are changes to carry (listed; the caller asks for confirmation)
git_flow_check_carry() {
  if ! git_has_changes; then
    return 0
  fi

  if [ "$(git_current_branch)" != "$1" ]; then
    git_check_clean
  fi

  echo "⚠️  The uncommitted changes on '$1' go along to the new branch :"
  git status --short --untracked-files=normal | sed 's/^/     /'
  echo
  return 1
}

# ----------------------------------------------------------------------------------------------------------------------
# Versions
# ----------------------------------------------------------------------------------------------------------------------

# Result : VERSION_LIST   - origin's version tags without the v, highest first, one per line
#          VERSION_LATEST - the highest of them; empty when there is none
# Local tags are ignored : some may never have been pushed, and tags from another machine may be missing.
git_flow_read_tags() {
  local TAG_LIST

  if ! TAG_LIST=$(git ls-remote --tags --refs --sort=-version:refname origin "refs/tags/v*"); then
    echo "❌ ERROR: Failed to read the tags of origin (git ls-remote)"
    setExit
  fi

  VERSION_LIST=$(echo "${TAG_LIST}" | sed -n -E 's#^.*refs/tags/v((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))$#\1#p')
  VERSION_LATEST=$(echo "${VERSION_LIST}" | sed -n '1p')
}

# Usage  : git_flow_is_newer "1.10.0" "1.9.3"   # 0 when the first version is higher
git_flow_is_newer() {
  local INDEX
  local VERSION_A
  local VERSION_B

  IFS=. read -r -a VERSION_A <<< "$1"
  IFS=. read -r -a VERSION_B <<< "$2"

  for INDEX in 0 1 2; do
    if [ "${VERSION_A[INDEX]}" -ne "${VERSION_B[INDEX]}" ]; then
      [ "${VERSION_A[INDEX]}" -gt "${VERSION_B[INDEX]}" ]
      return
    fi
  done
  return 1
}

# Usage  : git_flow_check_version ["<branch being finished>"]   # after git_flow_read_tags
# Checks the format, order and tag of BRANCH_VERSION.
git_flow_check_version() {
  if ! echo "${BRANCH_VERSION}" | grep -qE '^(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})$'; then
    echo "❌ ERROR: The version must be numbers in the form X.Y.Z (e.g. 1.3.0) : '${BRANCH_VERSION}'"
    git_flow_show_rename "$1"
    setExit
  fi

  if [ -n "${VERSION_LATEST}" ] && ! git_flow_is_newer "${BRANCH_VERSION}" "${VERSION_LATEST}"; then
    echo "❌ ERROR: The version must be higher than the last release : ${BRANCH_VERSION} (last release ${VERSION_LATEST})"
    git_flow_show_rename "$1"
    setExit
  fi

  # When the script is interrupted between tagging and pushing, the tag stays on this machine only.
  if git show-ref --verify --quiet "refs/tags/v${BRANCH_VERSION}"; then
    echo "❌ ERROR: This machine has a tag that origin does not have : v${BRANCH_VERSION}. If an earlier run left it, delete it and run again :"
    echo "   git tag -d v${BRANCH_VERSION}"
    setExit
  fi
}

# Usage  : git_flow_show_rename "<branch>"   # after git_flow_check_branch
# The version is read from the branch name, so changing it means renaming the branch. This prints that command.
# The branch on this machine can be behind origin. The new name starts at the checked commit, and the old name on origin is deleted only while it is still at that commit.
git_flow_show_rename() {
  local DELETE_COMMAND=""

  if [ -z "$1" ]; then
    return 0
  fi

  if [ -n "${BRANCH_REMOTE_SHA}" ]; then
    DELETE_COMMAND+=" && git push --force-with-lease=$1:${BRANCH_REMOTE_SHA} origin --delete $1"
  fi
  if git show-ref --verify --quiet "refs/heads/$1"; then
    DELETE_COMMAND+=" && git branch -D $1"
  fi
  echo "   Fix the version in the branch name, then run this script again :"
  echo "   git switch --no-overwrite-ignore -c ${1%%/*}/<new version> ${BRANCH_SHA:0:9} && git push -u origin ${1%%/*}/<new version>${DELETE_COMMAND}"
}

# Usage  : git_flow_read_version "release"
# Result : BRANCH_VERSION holds the version entered. A release suggests the next minor version, a hotfix the next patch.
git_flow_read_version() {
  local VERSION_NUMBERS
  local VERSION_NEXT

  git_flow_read_tags

  IFS=. read -r -a VERSION_NUMBERS <<< "${VERSION_LATEST:-0.0.0}"
  if [ "$1" == "hotfix" ]; then
    VERSION_NEXT="${VERSION_NUMBERS[0]}.${VERSION_NUMBERS[1]}.$((VERSION_NUMBERS[2] + 1))"
  else
    VERSION_NEXT="${VERSION_NUMBERS[0]}.$((VERSION_NUMBERS[1] + 1)).0"
  fi

  echo "ℹ️ Last release : ${VERSION_LATEST:-none}"
  echo -n "New version (X.Y.Z, Enter = ${VERSION_NEXT}) : "
  if ! read -r BRANCH_VERSION; then
    echo
    echo "[ ERROR ] No version was entered. Run this script from a terminal."
    setExit
  fi
  echo

  BRANCH_VERSION="${BRANCH_VERSION:-${VERSION_NEXT}}"
  BRANCH_VERSION="${BRANCH_VERSION#v}"
  git_flow_check_version
}

# Usage  : git_flow_check_order "hotfix"   # after git_flow_read_version; compares the new version with the open branch of the other kind (hotfix ↔ release)
# The hotfix ships first, so its version must be the lower one. Otherwise the open release cannot be released under its version.
git_flow_check_order() {
  local OTHER_KIND="release"
  local OTHER_VERSION

  if [ "$1" == "release" ]; then
    OTHER_KIND="hotfix"
  fi

  while IFS= LC_ALL=C read -r OTHER_VERSION; do
    # When a branch was merged and released on GitHub but not deleted, no version entered here can be in order.
    if [ -n "${VERSION_LATEST}" ] && ! git_flow_is_newer "${OTHER_VERSION}" "${VERSION_LATEST}"; then
      echo "❌ ERROR: A branch is left whose version is not higher than the last release (${VERSION_LATEST}) : ${OTHER_KIND}/${OTHER_VERSION}. Clean it up first :"
      echo "   ./scripts/utility/git/branch/${OTHER_KIND}/reset.sh"
      setExit
    fi
    if [ "$1" == "hotfix" ] && ! git_flow_is_newer "${OTHER_VERSION}" "${BRANCH_VERSION}"; then
      echo "❌ ERROR: A hotfix version must be lower than the open release : ${BRANCH_VERSION} (release/${OTHER_VERSION})"
      setExit
    fi
    if [ "$1" == "release" ] && ! git_flow_is_newer "${BRANCH_VERSION}" "${OTHER_VERSION}"; then
      echo "❌ ERROR: A release version must be higher than the open hotfix : ${BRANCH_VERSION} (hotfix/${OTHER_VERSION})"
      setExit
    fi
  done < <(git_flow_list_open "${OTHER_KIND}" | sed -n -E 's#^[a-z]+/([0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6})$#\1#p')
}

# ----------------------------------------------------------------------------------------------------------------------
# Starting · Saving · Cleaning up ( start.sh · stop.sh · reset.sh )
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_flow_create "<start branch>"   # creates BRANCH_NAME from that branch on origin
git_flow_create() {
  local CREATE_OPTION="-c"

  echo "🚀 Creating '${BRANCH_NAME}' from origin/$1..."
  echo
  git_check_overwrite "refs/remotes/origin/$1"

  # A branch of the same name, deleted on another machine, may be left here. If the start branch has all of its commits, move the name there.
  if [ -z "$(git_worktree_of "${BRANCH_NAME}")" ] && git merge-base --is-ancestor "refs/heads/${BRANCH_NAME}" "refs/remotes/origin/$1" 2>/dev/null; then
    CREATE_OPTION="-C"
  fi

  # Without --no-track the new branch would track the start branch, and `git pull` · `git push` would go there.
  if ! git switch --no-overwrite-ignore --no-track "${CREATE_OPTION}" "${BRANCH_NAME}" "refs/remotes/origin/$1"; then
    echo "❌ ERROR: Failed to create branch : ${BRANCH_NAME}. See the Git message above."
    git_show_kept
    echo "   If uncommitted changes overlap : git stash -u → run this script again → git stash pop"
    setExit
  fi
  echo
}

# Usage  : git_flow_resume   # switches to the existing BRANCH_NAME and updates it from origin
git_flow_resume() {
  git_flow_check_branch
  git_flow_check_deleted
  git_switch_branch "${BRANCH_NAME}" || setExit
  git_update_from_origin "${BRANCH_NAME}"
}

# Usage  : git_flow_stop "feature"   # commits the work on the current branch and pushes it
git_flow_stop() {
  local FLOW_TARGET="${BRANCH_DEVELOP}"

  git_check_repository

  # Unlike develop/stop.sh this does not switch branches : the script cannot decide where the work of another branch belongs.
  BRANCH_NAME=$(git_current_branch)
  if [[ "${BRANCH_NAME}" != "$1"/* ]]; then
    echo "❌ ERROR: Current branch is '${BRANCH_NAME:-detached HEAD}'. Run this on a $1 branch. To create one or switch to an existing one :"
    echo "   ./scripts/utility/git/branch/$1/start.sh"
    setExit
  fi

  git_commit_all "${BRANCH_NAME}"

  # The checks below must compare with origin as it is now, not with the last fetch.
  git_fetch_origin

  if [ "$1" == "feature" ]; then
    # Pushing a feature that another machine finished would bring the deleted branch back. A new branch without commits has nothing to push either.
    if ! git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_NAME}" \
      && git merge-base --is-ancestor HEAD "refs/remotes/origin/${FLOW_TARGET}" 2>/dev/null; then
      echo "ℹ️ Nothing to push. Every commit of this branch is already in '${FLOW_TARGET}'."
      echo "   If the branch is finished, delete it : ./scripts/utility/git/branch/feature/reset.sh"
      echo
      return 0
    fi
  else
    # Pushing the branch of a released version again would leave a release · hotfix on origin that differs from its tag.
    BRANCH_VERSION="${BRANCH_NAME#*/}"
    git_flow_read_tags
    if echo "${VERSION_LIST}" | grep -qxF "${BRANCH_VERSION}"; then
      if git merge-base --is-ancestor HEAD "refs/remotes/origin/${BRANCH_DEFAULT}"; then
        echo "ℹ️ Nothing to push. This version is already released : v${BRANCH_VERSION}"
        echo "   If the branch is finished, delete it : ./scripts/utility/git/branch/$1/reset.sh"
        echo
        return 0
      fi
      git_flow_refuse_released "$1"
    fi
  fi

  git_flow_check_deleted
  git_push_branch "${BRANCH_NAME}"
}

# Usage  : git_flow_check_reset "feature"   # choose the branch to drop, show the commits it would lose, and ask
# Result : BRANCH_BACKUPS holds the refs to back up
git_flow_check_reset() {
  local ref
  local FLOW_TARGET="${BRANCH_DEFAULT}"

  if [ "$1" == "feature" ] && git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    FLOW_TARGET="${BRANCH_DEVELOP}"
  fi

  git_flow_select "$1" "$(git_flow_list "$1")"
  BRANCH_REMOTE_SHA=$(git rev-parse --verify --quiet "refs/remotes/origin/${BRANCH_NAME}")

  # A branch that another work tree uses cannot be deleted. Check first, so that the run does not stop with only the one on origin deleted.
  if [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" == "refs/heads/${BRANCH_NAME}" ]; then
    git_check_overwrite "refs/remotes/origin/$(git_flow_home)"
  elif [ -n "$(git_worktree_of "${BRANCH_NAME}")" ]; then
    echo "❌ ERROR: '${BRANCH_NAME}' cannot be deleted because another work tree uses it. Run this in that folder : $(git_worktree_of "${BRANCH_NAME}")"
    setExit
  fi

  # Look at local and origin separately : even when they diverged or are older than a reset, backing up both loses no commit.
  BRANCH_BACKUPS=()
  for ref in "refs/heads/${BRANCH_NAME}" "refs/remotes/origin/${BRANCH_NAME}"; do
    if git show-ref --verify --quiet "${ref}" && ! git merge-base --is-ancestor "${ref}" "refs/remotes/origin/${FLOW_TARGET}"; then
      BRANCH_BACKUPS+=("${ref}")
      echo ">>>> Unmerged commits ( ${ref#refs/} )"
      echo
      git_show_commits "refs/remotes/origin/${FLOW_TARGET}..${ref}"
    fi
  done

  echo "⚠️  This deletes '${BRANCH_NAME}' (local and origin) without merging it. Other branches and tags are not changed."
  if [ "${#BRANCH_BACKUPS[@]}" -gt 0 ]; then
    echo "   The unmerged commits are kept as backup/ branches on this machine only, not on origin."
  else
    echo "   Every commit is in '${FLOW_TARGET}', so nothing is lost."
  fi
  echo
  git_confirm
}

# Backs up and deletes the BRANCH_NAME confirmed in git_flow_check_reset.
git_flow_reset() {
  local ref
  local LEAVE_ON=""

  for ref in "${BRANCH_BACKUPS[@]}"; do
    git_backup_ref "${ref}" "${BRANCH_NAME//\//-}"
  done

  # Delete on origin first. If that is refused, the local branch is still there to run again.
  if [ -n "${BRANCH_REMOTE_SHA}" ]; then
    if ! git push --no-follow-tags --force-with-lease="${BRANCH_NAME}:${BRANCH_REMOTE_SHA}" origin --delete "${BRANCH_NAME}"; then
      echo "❌ ERROR: Failed to delete remote branch : origin/${BRANCH_NAME}. The local branch was kept too."
      echo "   If Git says 'stale info', another machine has just pushed to it. Run again to see those commits too."
      setExit
    fi
    echo "✔ Deleted origin/${BRANCH_NAME}"
  fi

  if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
    # Step off the branch first. Moving to develop fails when another work tree uses it, so that comes after the deletion.
    if [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" == "refs/heads/${BRANCH_NAME}" ]; then
      LEAVE_ON=$(git_flow_home)
      git switch --quiet --detach
    fi
    # Merged or backed up, so -D loses no commit.
    if ! git branch -D "${BRANCH_NAME}"; then
      echo "❌ ERROR: Failed to delete local branch : ${BRANCH_NAME}"
      setExit
    fi
    echo "✔ Deleted local ${BRANCH_NAME}"
  fi
  if [ -n "${LEAVE_ON}" ]; then
    git_leave_on "${LEAVE_ON}"
  fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Finishing ( finish.sh )
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_flow_push "<SHA>:refs/heads/develop" …
# Pushes the merge results and deletes BRANCH_NAME on origin in one atomic push. If any part is refused, origin stays as it was.
# The deletion carries a lease with the checked commit, so the whole push is refused if another machine pushed to the branch meanwhile.
# Return : 0 - pushed / 1 - refused; HEAD is back on the starting branch
git_flow_push() {
  local PUSH_OPTIONS=(--atomic --no-follow-tags)
  local PUSH_REFS=("$@")

  if [ -n "${BRANCH_REMOTE_SHA}" ]; then
    PUSH_OPTIONS+=("--force-with-lease=${BRANCH_NAME}:${BRANCH_REMOTE_SHA}")
    PUSH_REFS+=(":refs/heads/${BRANCH_NAME}")
  fi

  if [ "${#PUSH_REFS[@]}" -eq 0 ] || git push "${PUSH_OPTIONS[@]}" origin "${PUSH_REFS[@]}"; then
    echo
    return 0
  fi

  git_return_to_start
  echo "❌ ERROR: Push rejected. origin and the local branches are unchanged."
  echo "   If Git says 'stale info' or 'fetch first', another machine has pushed meanwhile. Run this script again."
  echo "   If it is about permissions or a protected branch, fix the cause and run this script again."
  return 1
}

# Usage  : git_flow_close ["<branch to update too>"]   # a branch moved by the push, such as a back-merged release
# Updates this machine after the push : moves local branches that are behind to origin, goes to develop, then deletes BRANCH_NAME.
git_flow_close() {
  local FLOW_BRANCH

  for FLOW_BRANCH in "${BRANCH_DEFAULT}" "${BRANCH_DEVELOP}" "$@"; do
    git_sync_branch "${FLOW_BRANCH}"
  done

  git_leave_on "$(git_flow_home)"

  if ! git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
    return 0
  fi

  # `git branch -d` judges by the upstream and may refuse a merged branch. Check that it is still the merged commit, then delete it.
  if ! git merge-base --is-ancestor "refs/heads/${BRANCH_NAME}" "${BRANCH_SHA}"; then
    echo "⚠️ Local '${BRANCH_NAME}' was kept because it has new commits that were not merged : git log ${BRANCH_SHA:0:9}..${BRANCH_NAME}"
  elif git branch -D "${BRANCH_NAME}"; then
    echo "✔ Deleted the finished branch : ${BRANCH_NAME}"
  else
    echo "⚠️ Failed to delete local '${BRANCH_NAME}'. See the Git message above."
  fi
  echo
}

# Usage  : git_flow_check_finish "release"   # choose the release · hotfix to ship, check it, and ask
# Result : BRANCH_VERSION  - the version to release
#          BRANCH_RELEASED - yes when it is already released and only the branch has to go
#          BRANCH_BACK     - the branch to merge back into; empty when there is none
git_flow_check_finish() {
  git_flow_select "$1" "$(git_flow_list "$1")"
  git_flow_check_branch
  # A fix that was committed right on the default branch in a hurry belongs to this hotfix.
  if [ "$1" == "hotfix" ]; then
    git_check_pushed "${BRANCH_DEFAULT}" "${BRANCH_NAME}"
  else
    git_check_pushed "${BRANCH_DEFAULT}"
  fi
  git_flow_read_tags

  BRANCH_VERSION="${BRANCH_NAME#*/}"
  BRANCH_RELEASED="no"
  BRANCH_BACK=""

  if echo "${VERSION_LIST}" | grep -qxF "${BRANCH_VERSION}"; then
    if git merge-base --is-ancestor "${BRANCH_SHA}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
      BRANCH_RELEASED="yes"
      git_check_overwrite "refs/remotes/origin/$(git_flow_home)"
      echo "ℹ️ This version is already released : v${BRANCH_VERSION}"
      echo
      echo "⚠️  This deletes the leftover '${BRANCH_NAME}' (local and origin). Nothing is merged or tagged."
      echo
      git_confirm
      return 0
    fi
    git_flow_refuse_released "$1"
  fi

  git_flow_check_version "${BRANCH_NAME}"

  if git merge-base --is-ancestor "${BRANCH_SHA}" "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    echo "❌ ERROR: '${BRANCH_NAME}' has no commits to release."
    echo "   If you do not need the branch, clean it up : ./scripts/utility/git/branch/$1/reset.sh"
    echo "   If it was merged into '${BRANCH_DEFAULT}' on GitHub, only add the tag :"
    echo "   git tag -a v${BRANCH_VERSION} -m \"Release ${BRANCH_VERSION}\" origin/${BRANCH_DEFAULT} && git push origin v${BRANCH_VERSION}"
    setExit
  fi

  git_flow_check_deleted

  # Without the default branch's commits in this branch, the merge result is a combination nobody has tested.
  if ! git merge-base --is-ancestor "refs/remotes/origin/${BRANCH_DEFAULT}" "${BRANCH_SHA}"; then
    git_check_overwrite "${BRANCH_SHA}" "${BRANCH_SHA}...refs/remotes/origin/${BRANCH_DEFAULT}"
    echo "❌ ERROR: 'origin/${BRANCH_DEFAULT}' has commits that '${BRANCH_NAME}' does not have. Merge them and check the result first :"
    echo "   git switch ${BRANCH_NAME} && git merge -m \"chore: merge ${BRANCH_DEFAULT} into ${BRANCH_NAME}\" origin/${BRANCH_DEFAULT}"
    echo "   → check → ./scripts/utility/git/branch/$1/stop.sh → run this script again"
    setExit
  fi

  if [ "$1" == "release" ]; then
    # Releasing ahead of a hotfix ships the new version with that bug, and the open hotfix, now lower than the new version, could not be released.
    git_flow_refuse_open hotfix
  else
    # An open release takes the hotfix instead of develop : that release ships without the bug, and finishing it brings the fix to develop too.
    # Only the ones on origin count. A release dropped on another machine may be left here, and merging into that one alone would miss develop.
    BRANCH_BACK=$(git for-each-ref --format='%(refname)' "refs/remotes/origin/release/" | sed -e 's#^refs/remotes/origin/##')
    if [[ "${BRANCH_BACK}" == *$'\n'* ]]; then
      git_flow_refuse_open release
    fi
  fi

  if [ -n "${BRANCH_BACK}" ]; then
    git_check_pushed "${BRANCH_BACK}"
    git_check_related "refs/remotes/origin/${BRANCH_BACK}" "${BRANCH_BACK}"
  elif git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}"; then
    git_flow_check_develop
    BRANCH_BACK="${BRANCH_DEVELOP}"
  fi

  # What the work tree goes through while merging : the default branch → the merge result (same files as this branch) → the back-merge → the branch to stay on
  git_check_overwrite "refs/remotes/origin/${BRANCH_DEFAULT}" "${BRANCH_SHA}" "refs/remotes/origin/$(git_flow_home)"
  if [ -n "${BRANCH_BACK}" ]; then
    git_check_overwrite "refs/remotes/origin/${BRANCH_BACK}" "refs/remotes/origin/${BRANCH_BACK}...${BRANCH_SHA}"
  fi

  echo ">>>> Commits to release ( origin/${BRANCH_DEFAULT}..${BRANCH_NAME} )"
  echo
  git_show_commits "refs/remotes/origin/${BRANCH_DEFAULT}..${BRANCH_SHA}"

  echo "⚠️  This pushes the following in one go (no force) and then deletes '${BRANCH_NAME}' (local and origin)."
  echo "   1. merge '${BRANCH_NAME}' → '${BRANCH_DEFAULT}'"
  echo "   2. tag v${BRANCH_VERSION}"
  if [ -n "${BRANCH_BACK}" ]; then
    echo "   3. merge back '${BRANCH_DEFAULT}' → '${BRANCH_BACK}'"
  fi
  echo "   A pushed tag and the history of '${BRANCH_DEFAULT}' are not taken back. Fix a bug found after the release with a new hotfix."
  echo
  git_confirm
}

# Usage  : git_flow_refuse_released "release"   # ends the run when the branch of a released version has unreleased commits
git_flow_refuse_released() {
  echo "❌ ERROR: This version is already released : v${BRANCH_VERSION}. '${BRANCH_NAME}' has commits that were not released. Nothing was pushed."
  echo "   First clean up this branch (its commits stay as backup/ branches) : ./scripts/utility/git/branch/$1/reset.sh"
  echo "   Then move the commits you need to a new hotfix : ./scripts/utility/git/branch/hotfix/start.sh → git cherry-pick <commit>"
  setExit
}

# Merges the BRANCH_NAME confirmed in git_flow_check_finish into the default branch, tags it, merges back, and pushes it all at once.
# Whichever step fails, origin and the local branches stay as they were.
git_flow_finish() {
  local DEFAULT_SHA
  local TAG_NAME="v${BRANCH_VERSION}"
  local PUSH_REFS=()

  if [ "${BRANCH_RELEASED}" == "no" ]; then
    echo "🔀 Step 1 : Merging ${BRANCH_NAME} into ${BRANCH_DEFAULT}..."
    echo

    if ! git_merge_detached "refs/remotes/origin/${BRANCH_DEFAULT}" "${BRANCH_SHA}" "chore: merge ${BRANCH_NAME} into ${BRANCH_DEFAULT}" --no-ff; then
      echo "❌ ERROR: The merge failed and was aborted. No branch was changed. Fix the cause in the Git message above, then run this script again."
      setExit
    fi
    DEFAULT_SHA="${MERGED_SHA}"
    echo

    echo "🏷️ Step 2 : Tagging the version : ${TAG_NAME}"
    echo

    if ! git tag -a "${TAG_NAME}" -m "Release ${BRANCH_VERSION}" "${DEFAULT_SHA}"; then
      git_return_to_start
      echo "❌ ERROR: Tagging failed and everything was undone. No branch was changed. Fix the cause in the Git message above, then run this script again."
      setExit
    fi
    PUSH_REFS=("${DEFAULT_SHA}:refs/heads/${BRANCH_DEFAULT}" "refs/tags/${TAG_NAME}")

    if [ -n "${BRANCH_BACK}" ]; then
      echo "🔁 Step 3 : Merging ${BRANCH_DEFAULT} back into ${BRANCH_BACK}..."
      echo

      if ! git_merge_detached "refs/remotes/origin/${BRANCH_BACK}" "${DEFAULT_SHA}" "chore: merge ${BRANCH_DEFAULT} into ${BRANCH_BACK}" --ff; then
        git tag -d "${TAG_NAME}"
        echo "❌ ERROR: Merging back into '${BRANCH_BACK}' failed and everything was undone. No branch or tag was changed."
        echo "   If it is a conflict, resolve it on '${BRANCH_BACK}' first, push it, and run this script again :"
        echo "   git switch ${BRANCH_BACK} && git pull --ff-only origin ${BRANCH_BACK} && git merge --no-ff -m \"chore: merge ${BRANCH_NAME} into ${BRANCH_BACK}\" ${BRANCH_SHA:0:9}"
        echo "   → fix → git add -u → git commit → ./scripts/utility/git/branch/${BRANCH_BACK%%/*}/stop.sh"
        setExit
      fi
      PUSH_REFS+=("${MERGED_SHA}:refs/heads/${BRANCH_BACK}")
    else
      echo "ℹ️ Step 3 : origin has no '${BRANCH_DEVELOP}', so there is nothing to merge back. develop/start.sh creates it from '${BRANCH_DEFAULT}'."
    fi
    echo
  fi

  echo "🚀 Step 4 : Pushing everything at once (atomic)..."
  echo

  if ! git_flow_push "${PUSH_REFS[@]}"; then
    if [ "${BRANCH_RELEASED}" == "no" ]; then
      git tag -d "${TAG_NAME}"
    fi
    setExit
  fi

  echo "🧹 Step 5 : Cleaning up the local branches..."
  echo
  git_flow_close "${BRANCH_BACK}"

  if [ "${BRANCH_RELEASED}" == "yes" ]; then
    echo "✨ Cleaned up branch '${BRANCH_NAME}'. v${BRANCH_VERSION} was already released, so nothing was merged or tagged."
  else
    echo "✨ v${BRANCH_VERSION} is released. Deploy it separately; this script does not deploy."
  fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Check the branches before a reset ( main/clear.sh )
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_flow_name "refs/remotes/origin/feature/login"   # prints only the branch name of a ref (feature/login)
git_flow_name() {
  local FLOW_BRANCH="${1#refs/heads/}"

  echo "${FLOW_BRANCH#refs/remotes/origin/}"
}

# Usage  : git_flow_list_names   # prints the name of every branch left besides the default branch, one per line. develop comes first
# Whatever its name : a reset also makes the work on branches other than feature · release · hotfix unmergeable. backup/ is left out because it already is a copy,
# and temp_branch because main/clear.sh uses it for a moment. Names are handled as bytes (LC_ALL=C), so one that is not UTF-8 is not lost.
# When Git is set up to also fetch refs that are not branches, such as pull requests, into refs/remotes/origin/, those are left out. origin has no such branches.
git_flow_list_names() {
  {
    git config --get-all remote.origin.fetch | LC_ALL=C sed -n -e '/^+\{0,1\}refs\/heads\//d' -e 's/^[^:]*:/- /p'
    git for-each-ref --format='%(refname)' refs/heads/ refs/remotes/origin/
  } | LC_ALL=C awk -v main="${BRANCH_DEFAULT}" -v first="${BRANCH_DEVELOP}" '
    /^- / {star = index($2, "*"); if (star) prefix[substr($2, 1, star - 1)] = 1; else exact[$2] = 1; next}
    $0 in exact {next}
    {
      for (extra in prefix) if (index($0, extra) == 1) next
      sub(/^refs\/(heads|remotes\/origin)\//, "")
    }
    $0 != "HEAD" && $0 != main && $0 != "temp_branch" && !/^backup\// {print ($0 == first ? 0 : 1) " " $0}
  ' | LC_ALL=C sort -u | LC_ALL=C cut -c 3-
}

# Usage  : git_flow_list_rest   # prints the ref of every branch that is left, one per line
# When the local or the origin branch contains all of the other, only that one is printed. When they diverged, both are.
git_flow_list_rest() {
  local FLOW_BRANCH
  local LOCAL_REF
  local REMOTE_REF

  git_flow_list_names | while IFS= LC_ALL=C read -r FLOW_BRANCH; do
    LOCAL_REF="refs/heads/${FLOW_BRANCH}"
    REMOTE_REF="refs/remotes/origin/${FLOW_BRANCH}"
    if ! git show-ref --verify --quiet "${LOCAL_REF}"; then
      echo "${REMOTE_REF}"
    elif ! git show-ref --verify --quiet "${REMOTE_REF}" || git merge-base --is-ancestor "${REMOTE_REF}" "${LOCAL_REF}"; then
      echo "${LOCAL_REF}"
    elif git merge-base --is-ancestor "${LOCAL_REF}" "${REMOTE_REF}"; then
      echo "${REMOTE_REF}"
    else
      echo "${LOCAL_REF}"
      echo "${REMOTE_REF}"
    fi
  done
}

# Usage  : git_flow_show_detached   # tells about work that this script cannot merge, in other work trees that are not on a branch
git_flow_show_detached() {
  local FLOW_WORKTREE
  local COMMIT_COUNT
  local CHANGE_COUNT

  git_list_detached | while IFS= LC_ALL=C read -r FLOW_WORKTREE; do
    # A folder in the middle of a rebase · bisect is shown together with its branch.
    if [ ! -d "${FLOW_WORKTREE}" ] || [ "${FLOW_WORKTREE}" == "$(git rev-parse --show-toplevel)" ] \
      || git show-ref --verify --quiet "refs/heads/$(git_paused_branch "${FLOW_WORKTREE}")"; then
      continue
    fi
    if ! git -C "${FLOW_WORKTREE}" rev-parse --verify --quiet HEAD >/dev/null 2>&1; then
      echo "⚠️ The link to a work tree is broken, so its uncommitted changes could not be checked (was the repository folder moved?) : ${FLOW_WORKTREE}"
      echo "   Quit, repair the link, and run this script again : git worktree repair"
      echo
      continue
    fi
    COMMIT_COUNT=$(git -C "${FLOW_WORKTREE}" rev-list --count HEAD --not --branches --remotes)
    CHANGE_COUNT=$(git -C "${FLOW_WORKTREE}" status --porcelain --untracked-files=normal | grep -c '.')
    if [ "${COMMIT_COUNT}" -gt 0 ] || [ "${CHANGE_COUNT}" -gt 0 ]; then
      echo "⚠️ A work tree that is not on a branch has work in it (commits on no branch : ${COMMIT_COUNT}, uncommitted changes : ${CHANGE_COUNT}) : ${FLOW_WORKTREE}"
      echo "   This script does not merge that work. To include it in the reset, exit, then create a branch and commit in that folder : git switch -c <new branch name>"
      echo
    fi
  done
}

# Usage  : git_flow_show_work "<ref>"   # shows the last commit, and what is not committed or not pushed yet on that branch
git_flow_show_work() {
  local FLOW_BRANCH
  local FLOW_WORKTREE
  local FLOW_CHANGES=""
  FLOW_BRANCH=$(git_flow_name "$1")
  FLOW_WORKTREE=$(git_worktree_of "${FLOW_BRANCH}")

  echo ">>>> $(git rev-parse --abbrev-ref "$1") : $(git log -1 --date=short --format='%h (%ad) %an - %s' "$1")"

  # The changes in this folder were checked before (git_check_clean). Only the other work trees are looked at here.
  if [ -d "${FLOW_WORKTREE}" ] && ! FLOW_CHANGES=$(git -C "${FLOW_WORKTREE}" status --porcelain --untracked-files=normal 2>/dev/null); then
    echo "   Uncommitted changes : not checked. The link to the work tree that uses this branch is broken (was the repository folder moved?) : ${FLOW_WORKTREE}"
    echo "   Quit, repair the link, and run this script again : git worktree repair"
  elif [ -n "${FLOW_CHANGES}" ]; then
    echo "   Uncommitted changes : $(printf '%s\n' "${FLOW_CHANGES}" | grep -c '.'). A merge does not take them. To include them, quit and commit them in that folder first : ${FLOW_WORKTREE}"
  else
    echo "   Uncommitted changes : none"
  fi
  echo "   Commits not pushed to origin : $(git rev-list --count "$1" --not --remotes=origin)"

  # A branch that was pushed once tracks the same name on origin. When it does and origin no longer has it, it was deleted there.
  if ! git show-ref --verify --quiet "refs/remotes/origin/${FLOW_BRANCH}" \
    && [ "$(git config --get "branch.${FLOW_BRANCH}.merge")" == "refs/heads/${FLOW_BRANCH}" ]; then
    echo "   It was deleted on origin. It may have been finished or dropped on another machine or on GitHub."
  fi
  # The two diverged when neither the number of local-only commits nor that of origin-only commits is 0. Empty when one of the branches does not exist.
  if [[ "$(git rev-list --left-right --count "refs/heads/${FLOW_BRANCH}...refs/remotes/origin/${FLOW_BRANCH}" 2>/dev/null)" == [1-9]*$'\t'[1-9]* ]]; then
    echo "   '${FLOW_BRANCH}' has different commits on this machine and on origin, so the two are checked separately."
  fi
}

# Usage  : git_flow_review "<ref>"   # shows the state of one ref printed by git_flow_list_rest, and asks whether to merge it if it can be merged
# Compares with BRANCH_SHA (the tip of the default branch). Commits that are already in a branch chosen before are not counted again.
# Result : adds the refs to merge to BRANCH_CHOSEN, and a develop that moves without a merge to BRANCH_BACKUPS. The rest stay as they are.
git_flow_review() {
  local num
  local MENU_CHOICE=""
  local BASE_LABEL
  local FLOW_BRANCH
  local FLOW_LABEL
  local COMMIT_COUNT
  local FILE_COUNT
  # Without a local default branch, compare with the one on origin.
  BASE_LABEL="refs/heads/${BRANCH_DEFAULT}"
  if ! git show-ref --verify --quiet "${BASE_LABEL}"; then
    BASE_LABEL="refs/remotes/origin/${BRANCH_DEFAULT}"
  fi
  BASE_LABEL=$(git_label "${BASE_LABEL}")
  FLOW_BRANCH=$(git_flow_name "$1")
  FLOW_LABEL=$(git_label "$1")

  git_flow_show_work "$1"

  if git merge-base --is-ancestor "$1" "${BRANCH_SHA}"; then
    echo "   Commits that '${BRANCH_DEFAULT}' does not have : 0. There is nothing to merge."
    echo
    return 0
  fi

  if ! git merge-base "${BRANCH_SHA}" "$1" >/dev/null; then
    FILE_COUNT=$(git diff --name-only --no-renames --diff-filter=A "${BRANCH_SHA}" "$1" | grep -c '.')
    echo "   It shares no history with '${BRANCH_DEFAULT}' and cannot be merged (it may be a branch from before an earlier reset)."
    echo "   Commits : $(git rev-list --count "$1"), files that differ from '${BRANCH_DEFAULT}' : $(git diff --name-only --no-renames "${BRANCH_SHA}" "$1" | grep -c '.') (only on this branch : ${FILE_COUNT}). To look at them : git diff --stat ${BASE_LABEL} ${FLOW_LABEL} --"
    if [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ]; then
      echo "   It is kept as a backup/ branch on this machine and then moved to the reset commit."
      BRANCH_BACKUPS+=("$1")
    else
      echo "   It stays as it is. If you need files from it, exit and take them out : git restore --source=${FLOW_LABEL} -- <file>"
    fi
    echo
    return 0
  fi

  COMMIT_COUNT=$(git rev-list --count "$1" --not "${BRANCH_SHA}" "${BRANCH_CHOSEN[@]}")
  if [ "${COMMIT_COUNT}" -eq 0 ]; then
    echo "   Every commit that '${BRANCH_DEFAULT}' does not have is in a branch you chose before, so it is merged along with it."
    echo
    BRANCH_CHOSEN+=("$1")
    return 0
  fi

  FILE_COUNT=$(git log --format= --name-only "$1" --not "${BRANCH_SHA}" "${BRANCH_CHOSEN[@]}" | sort -u | grep -c '.')
  echo "   Commits that '${BRANCH_DEFAULT}' does not have : ${COMMIT_COUNT} (files : ${FILE_COUNT}). To look at them : git diff ${BASE_LABEL}...${FLOW_LABEL} --"
  echo
  git_show_commits "$1" --not "${BRANCH_SHA}" "${BRANCH_CHOSEN[@]}"

  case "${FLOW_BRANCH}" in
  "${BRANCH_DEVELOP}")
    echo "   Without a merge, these commits stay only in a backup/ branch on this machine, and '${FLOW_BRANCH}' moves to the reset commit."
    ;;
  release/* | hotfix/*)
    echo "   Merging it here adds no version tag. To release it with its version, exit and run this first : ./scripts/utility/git/branch/${FLOW_BRANCH%%/*}/finish.sh"
    ;;
  esac
  if [ "${FLOW_BRANCH}" != "${BRANCH_DEVELOP}" ]; then
    if [ -n "$(git_worktree_of "${FLOW_BRANCH}")" ]; then
      echo "   Even when merged, this branch is not deleted, because another work tree uses it."
    else
      echo "   If you merge it, this branch is deleted after the reset (its commits are kept as a backup/ branch on this machine)."
    fi
    echo "   If you do not, it stays as it is, but after the reset it shares no history and cannot be merged like this."
  fi
  echo "Merge '$(git rev-parse --abbrev-ref "$1")' into '${BRANCH_DEFAULT}' before the reset?"
  PS3="Menu: "
  select num in "merge" "do not merge" "exit"; do
    case "${REPLY}" in
    1)
      MENU_CHOICE="merge"
      break
      ;;
    2)
      MENU_CHOICE="keep"
      break
      ;;
    3)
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

  # A menu closed by the end of the input (EOF) is not a choice.
  if [ -z "${MENU_CHOICE}" ]; then
    echo "[ ERROR ] Nothing was selected. No branch or commit was changed."
    setExit
  fi

  if [ "${MENU_CHOICE}" == "merge" ]; then
    git_check_overwrite "${BRANCH_SHA}...$1"
    BRANCH_CHOSEN+=("$1")
  elif [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ]; then
    BRANCH_BACKUPS+=("$1")
  fi
}

# Usage  : git_flow_show_rest "<commit with everything merged>" "<reset commit>"   # used after the reset is done
# Tells what to do with each branch that this reset cut off from the history. Branches that were cut off before are left out.
# The local and the origin branch are looked at separately. When only one of them is in the default branch, deleting by name would lose the commits that only the other one has.
git_flow_show_rest() {
  local ref
  local FLOW_BRANCH
  local DONE_REFS
  local KEEP_REFS
  local DONE_LINES=""
  local KEEP_LINES=""

  while IFS= LC_ALL=C read -r FLOW_BRANCH; do
    if [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ]; then
      continue
    fi
    DONE_REFS=()
    KEEP_REFS=()
    for ref in "refs/heads/${FLOW_BRANCH}" "refs/remotes/origin/${FLOW_BRANCH}"; do
      if ! git show-ref --verify --quiet "${ref}" || ! git merge-base "$1" "${ref}" >/dev/null; then
        continue
      elif git merge-base --is-ancestor "${ref}" "$1"; then
        DONE_REFS+=("${ref}")
      else
        KEEP_REFS+=("${ref}")
      fi
    done

    if [ "${#KEEP_REFS[@]}" -gt 0 ]; then
      KEEP_LINES+="$(git_flow_show_move "$1" "$2" "${KEEP_REFS[@]}")"$'\n'
    elif [ "${#DONE_REFS[@]}" -gt 0 ]; then
      DONE_LINES+="$(git_flow_show_delete "$2" "${DONE_REFS[@]}")"$'\n'
    fi
  done < <(git_flow_list_names)

  if [ -n "${DONE_LINES}" ]; then
    echo "ℹ️ Branches are left whose commits are all in '${BRANCH_DEFAULT}'. Delete them if you do not need them :"
    echo "${DONE_LINES}"
  fi
  if [ -n "${KEEP_LINES}" ]; then
    echo "ℹ️ The branches you did not merge are still on the history from before the reset. To go on working on one, move it onto the new '${BRANCH_DEFAULT}'. It becomes one commit, and the original commits stay in backup/ :"
    printf '%s' "${KEEP_LINES}"
    echo "   On a conflict, fix it in the folder where the command ran (with cd, that folder), run git add -u && git commit --no-edit, and go on with the next command of the same line."
    echo
  fi
}

# Usage  : git_flow_show_delete "<reset commit>" "<ref>" …   # prints the commands that delete one branch whose commits are all in the default branch. The refs are its local · origin side
git_flow_show_delete() {
  local ref
  local RESET_SHA="$1"
  local FLOW_BRANCH
  local FLOW_LABEL
  local FLOW_WORKTREE
  shift
  FLOW_BRANCH=$(git_flow_name "$1")
  FLOW_LABEL=$(git_quote "${FLOW_BRANCH}")
  FLOW_WORKTREE=$(git_worktree_of "${FLOW_BRANCH}")

  for ref in "$@"; do
    if [[ "${ref}" != refs/heads/* ]]; then
      echo "   git push --force-with-lease=${FLOW_LABEL}:$(git rev-parse "${ref}") origin --delete $(git_quote "refs/heads/${FLOW_BRANCH}")"
    elif [ -z "${FLOW_WORKTREE}" ]; then
      echo "   git branch -D ${FLOW_LABEL}"
    elif [ ! -d "${FLOW_WORKTREE}" ]; then
      echo "   git worktree remove $(git_quote "${FLOW_WORKTREE}") && git branch -D ${FLOW_LABEL}"
    else
      # Commits made in that folder would pile up on the cut-off history and could not be merged next time. Deleting the folder would also delete its ignored files, so only the branch is deleted.
      echo "   Another work tree uses '${FLOW_BRANCH}'. To go on using it, move it to the new '${BRANCH_DEFAULT}' with the first command. If you no longer need it, delete it with the second (the folder stays) :"
      echo "   git -C $(git_quote "${FLOW_WORKTREE}") switch --no-overwrite-ignore -C ${FLOW_LABEL} ${RESET_SHA:0:9}"
      echo "   git -C $(git_quote "${FLOW_WORKTREE}") switch --no-overwrite-ignore --detach ${RESET_SHA:0:9} && git branch -D ${FLOW_LABEL}"
    fi
  done
}

# Usage  : git_flow_show_move "<commit with everything merged>" "<reset commit>" "<ref>" …   # prints the command that moves one branch that was not merged onto the new default branch
# It is merged with the default branch from before the reset on the old history, and the result goes onto the reset commit as one commit. A rebase would drop merge commits and what was edited in them.
# directoryRenames is off for the same reason as in git_merge_detached. The branch is not touched until the new commit is complete (detached HEAD). Nothing is lost when it stops halfway, and because it is one line, the rest never runs in another place.
git_flow_show_move() {
  local MERGED_SHA="$1"
  local RESET_SHA="$2"
  local FLOW_BRANCH
  local FLOW_LABEL
  local FLOW_WORKTREE
  local FLOW_FILES
  local FLOW_COMMAND=""
  shift 2
  # When one side contains all of the other, only that side is moved.
  if [ "$#" -eq 2 ]; then
    if git merge-base --is-ancestor "$2" "$1"; then
      set -- "$1"
    elif git merge-base --is-ancestor "$1" "$2"; then
      set -- "$2"
    fi
  fi
  FLOW_BRANCH=$(git_flow_name "$1")
  FLOW_LABEL=$(git_quote "${FLOW_BRANCH}")
  FLOW_WORKTREE=$(git_worktree_of "${FLOW_BRANCH}")

  # After the move the local branch points to the new commit. Commits that only it has and that are not merged along (such as history from before an earlier reset) are backed up first.
  if [ "$1" != "refs/heads/${FLOW_BRANCH}" ] && git show-ref --verify --quiet "refs/heads/${FLOW_BRANCH}" \
    && ! git merge-base --is-ancestor "refs/heads/${FLOW_BRANCH}" "$1"; then
    FLOW_COMMAND="git branch --force --no-track $(git_quote "backup/${FLOW_BRANCH//\//-}-$(git rev-parse --short "refs/heads/${FLOW_BRANCH}")") $(git_label "refs/heads/${FLOW_BRANCH}") && "
  fi
  FLOW_COMMAND+="git switch --no-overwrite-ignore --detach $(git_label "$1")"
  if [ "$#" -eq 2 ]; then
    FLOW_COMMAND+=" && git -c merge.directoryRenames=false merge --no-ff --no-edit $(git_label "$2")"
  fi
  FLOW_COMMAND+=" && git branch --force --no-track $(git_quote "backup/${FLOW_BRANCH//\//-}-")\$(git rev-parse --short HEAD) && git -c merge.directoryRenames=false merge --no-ff --no-edit ${MERGED_SHA:0:9}"
  FLOW_COMMAND+=" && git reset --soft ${RESET_SHA:0:9} && git commit --allow-empty -m $(git_quote "chore: squash ${FLOW_BRANCH} onto the new ${BRANCH_DEFAULT}") && git switch -C ${FLOW_LABEL}"

  if [ -d "${FLOW_WORKTREE}" ]; then
    echo "   Another work tree uses '${FLOW_BRANCH}', so it is moved in that folder. If that folder has uncommitted changes, commit them first :"
    FLOW_COMMAND="(cd $(git_quote "${FLOW_WORKTREE}") && ${FLOW_COMMAND})"
  elif [ -n "${FLOW_WORKTREE}" ]; then
    echo "   The folder of the work tree that used '${FLOW_BRANCH}' is gone. This clears the record that is left and then moves the branch :"
    FLOW_COMMAND="git worktree remove $(git_quote "${FLOW_WORKTREE}") && ${FLOW_COMMAND}"
    FLOW_WORKTREE=""
  else
    echo "   '${FLOW_BRANCH}' :"
  fi

  # A merge silently overwrites files of this machine that are in .gitignore. Look for them in the folder where the command will run, and tell in advance.
  if ! FLOW_FILES=$(cd "${FLOW_WORKTREE:-.}" && git_list_overwrite "$1" "$1...${MERGED_SHA}" ${2:+"$1...$2"}); then
    echo "   Could not check whether moving '${FLOW_BRANCH}' overwrites files of this machine that are in .gitignore. Copy the ones you need to another place first :"
  elif [ -n "${FLOW_FILES}" ]; then
    echo "   Moving '${FLOW_BRANCH}' overwrites files of this machine that are in .gitignore. Move these files to another place first :"
    printf '%s\n' "${FLOW_FILES}" | sed -e 's/^/     /'
  fi
  echo "   ${FLOW_COMMAND}"
}
