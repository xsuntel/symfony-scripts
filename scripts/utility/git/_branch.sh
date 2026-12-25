#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch
# ----------------------------------------------------------------------------------------------------------------------
# Sourced only : the checks, switching, saving and merging that the branch scripts share.
# A git_check_* function that fails prints the reason and what to do, then ends with setExit. It has changed nothing itself.

# The permanent development branch. The default branch (main) is not named here; it is read from origin (git_default_branch).
BRANCH_DEVELOP="develop"

# State passed between the functions. Cleared first, so a variable of the same name in the environment cannot leak in.
#   BRANCH_START      - the branch a merge started from ( git_merge_detached → git_return_to_start )
#   BRANCH_REMOTE_SHA - checked tip of the remote branch that a push deletes ( git_flow_push )
BRANCH_START=""
BRANCH_REMOTE_SHA=""

# ----------------------------------------------------------------------------------------------------------------------
# Checks
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : if git_operation_in_progress; then setExit; fi
# Return : 0 - a merge · cherry-pick · revert · rebase · bisect or an unresolved conflict is pending; prints why and Git's hints
#          1 - nothing in progress and no conflict
git_operation_in_progress() {
  local GIT_STATE

  # sequencer : when a multi-commit cherry-pick or revert is resolved with `git commit`, *_HEAD goes away and only this stays.
  for GIT_STATE in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer BISECT_LOG; do
    if [ -e "$(git rev-parse --git-path "${GIT_STATE}")" ]; then
      echo "❌ ERROR: A git operation is in progress (${GIT_STATE}). Finish or abort it first, as Git says below :"
      echo
      # The commands to finish or abort differ per state, so show Git's own hints instead of spelling them out.
      git -c advice.statusHints=true status --long
      echo
      return 0
    fi
  done

  # A conflict from `git stash pop` leaves none of the state files above.
  if [ -n "$(git ls-files --unmerged)" ]; then
    echo "❌ ERROR: There are unresolved conflicts. Resolve them first, as Git says below :"
    echo
    git -c advice.statusHints=true status --long
    echo
    return 0
  fi

  return 1
}

# Usage : if git_has_changes; then …   # 0 when there are uncommitted changes, new files included
# `git add -A` takes new files even where status.showUntrackedFiles=no hides them, so the checks and the lists look past that setting too.
git_has_changes() {
  [ -n "$(git status --porcelain --untracked-files=normal)" ]
}

# Checks that need no network : work tree · origin · unfinished git operation · a commit that is on no branch
git_check_repository() {
  # Git's own error stays visible. A folder owned by someone else (dubious ownership) also stops here.
  if ! git rev-parse --is-inside-work-tree >/dev/null; then
    echo "❌ ERROR: Not a git work tree : ${PWD}"
    setExit
  fi

  if ! git remote get-url origin >/dev/null 2>&1; then
    echo "❌ ERROR: There is no remote : origin"
    setExit
  fi

  # In a clone with a cut-off history (--depth) even a healthy develop looks like one from before a reset, and develop/reset.sh would move it.
  if [ "$(git rev-parse --is-shallow-repository)" == "true" ]; then
    echo "❌ ERROR: This clone has only part of the history (shallow clone), so it cannot tell which branches share it. Fetch all of it :"
    echo "   git remote set-branches origin '*' && git fetch --unshallow origin"
    setExit
  fi

  # In a clone of one branch (--single-branch) the branches on origin look missing and would be created again.
  if ! git config --get-all remote.origin.fetch | grep -qxF "+refs/heads/*:refs/remotes/origin/*"; then
    echo "❌ ERROR: This clone fetches only some of the branches on origin (single-branch). Make it fetch all of them :"
    echo "   git remote set-branches origin '*'"
    setExit
  fi

  if git_operation_in_progress; then
    setExit
  fi

  # A commit made on a detached HEAD is on no branch; after a switch only the reflog can find it.
  if ! git symbolic-ref --quiet HEAD >/dev/null && [ -z "$(git for-each-ref --contains HEAD --count=1 --format='%(refname)')" ]; then
    echo "❌ ERROR: HEAD is on a commit that no branch has (detached HEAD) : $(git log -1 --format='%h %s')"
    echo "   Keep it : git switch -c <new branch name>"
    echo "   Drop it : git switch ${BRANCH_DEVELOP}"
    setExit
  fi
}

# Usage : git_check_clean ["<branch to go to>"]   # changes are fine when that branch is already checked out
# Uncommitted changes follow a branch switch and mix into other work. Tells how to save them on the current branch.
# shellcheck disable=SC2120  # the argument is optional and most entry points pass none
git_check_clean() {
  local CURRENT_BRANCH
  CURRENT_BRANCH=$(git_current_branch)

  if [ "${CURRENT_BRANCH:-/}" == "$1" ] || ! git_has_changes; then
    return 0
  fi

  git_check_nested
  echo "❌ ERROR: There are uncommitted changes. Save them first :"
  case "${CURRENT_BRANCH}" in
  feature/* | release/* | hotfix/*)
    echo "   ./scripts/utility/git/branch/${CURRENT_BRANCH%%/*}/stop.sh"
    ;;
  "${BRANCH_DEVELOP}" | "$(git_default_branch)")
    echo "   ./scripts/utility/git/branch/develop/stop.sh"
    # Without develop on origin, the repository may not use it. stop.sh would create it and push it.
    if ! git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}"; then
      echo "   If this repository does not use '${BRANCH_DEVELOP}', do not create it. Put the changes aside : git stash -u → run this script again → git stash pop"
    fi
    ;;
  "")
    echo "   Create a branch with git switch -c <new branch name> and commit there, or put them aside with git stash -u (HEAD is detached)"
    ;;
  *)
    echo "   Commit them on '${CURRENT_BRANCH}' by hand, or put them aside with git stash -u"
    ;;
  esac
  if [ -n "$1" ]; then
    echo "   If they belong on '$1', take them along : git stash -u → run this script again → git stash pop"
  fi
  git_show_kept
  setExit
}

# For a folder that holds another repository or work tree (git worktree), `git add -A` commits only a link without the content, and `git stash -u` cannot put it aside.
git_check_nested() {
  local NESTED_FOLDERS
  # In the list of new files, only a folder with a repository inside ends with /.
  NESTED_FOLDERS=$(git ls-files --others --exclude-standard -z | tr '\0' '\n' | LC_ALL=C grep '/$')

  if [ -z "${NESTED_FOLDERS}" ]; then
    return 0
  fi

  echo "❌ ERROR: These folders hold another Git repository or work tree (git worktree). A commit would push only a link without the content. Nothing was committed :"
  printf '%s\n' "${NESTED_FOLDERS}" | sed -e 's/^/   /'
  echo "   Add them to .gitignore or move them out of the repository, then run this script again."
  setExit
}

# Usage  : git_list_kept "<commit>"   # prints, one per line, the files that the commit has and the index does not, but that are still in the folder (git rm --cached)
git_list_kept() {
  local FILE

  git diff --cached --name-only --no-renames --diff-filter=D -z "$1" -- | while IFS= LC_ALL=C read -r -d '' FILE; do
    if [ -f "${FILE}" ] || [ -L "${FILE}" ]; then
      printf '%s\n' "${FILE}"
    fi
  done
}

# Usage  : git_kept_command   # prints the command that commits first that those files are no longer tracked
# A changed .gitignore goes with it. Left out, git stash would put its new line aside too, and the untracked file would show up as a new one.
git_kept_command() {
  local FILE
  local IGNORE_FILES=""

  while IFS= LC_ALL=C read -r -d '' FILE; do
    IGNORE_FILES+=" $(git_quote "${FILE}")"
  done < <(git ls-files --modified --others --exclude-standard -z -- ':(glob)**/.gitignore')
  echo "${IGNORE_FILES:+git add --${IGNORE_FILES} && }git commit -m \"chore: stop tracking local files\""
}

# Usage  : git_show_kept   # before guidance that uses `git stash`
# git stash does not restore the index. A file taken out of Git is tracked again when the stash is popped, and the next commit gets what this machine has in it (real values in .env).
git_show_kept() {
  local KEPT_FILES
  KEPT_FILES=$(git_list_kept HEAD)

  if [ -n "${KEPT_FILES}" ]; then
    echo "   Commit before you use git stash. Files that you took out of Git (git rm --cached) would be tracked again when you pop it : $(git_kept_command)"
    printf '%s\n' "${KEPT_FILES}" | sed -e 's/^/     /'
  fi
}

# Usage  : git_check_related "<commit>" "<branch name to show>"   # after git_fetch_origin
# No common ancestor means a history from before main/clear.sh reset the default branch.
git_check_related() {
  local TARGET_BRANCH="${2#origin/}"

  if git merge-base "$1" "refs/remotes/origin/${BRANCH_DEFAULT}" >/dev/null; then
    return 0
  fi

  echo "❌ ERROR: '$2' and 'origin/${BRANCH_DEFAULT}' share no history (was '${BRANCH_DEFAULT}' reset?)."
  echo "   They cannot be merged, and a push would bring the deleted history back to origin. Nothing was pushed; your commits are kept."
  echo "   Back it up and clean up : ./scripts/utility/git/branch/${TARGET_BRANCH%%/*}/reset.sh"
  setExit
}

# Usage  : git_has_unpushed "<branch>"   # after git_fetch_origin
# Return : 0 - the local branch has commits that no branch of origin has
git_has_unpushed() {
  local COMMIT_COUNT
  COMMIT_COUNT=$(git rev-list --count "refs/heads/$1" --not --remotes=origin 2>/dev/null)

  [ "${COMMIT_COUNT:-0}" -gt 0 ]
}

# Usage  : git_check_pushed "<branch>" ["<branch to move to>"]   # after git_fetch_origin
# Merges and rebases work on origin's branches. A commit that is only local would be left out, so it must be pushed first.
# For commits made right on the default branch, it also tells how to move them to the branch they belong to (develop by default).
git_check_pushed() {
  local TARGET_BRANCH="$1"
  local MOVE_BRANCH="${2:-${BRANCH_DEVELOP}}"
  local MOVE_COMMAND=""
  local MOVE_SHA
  local LOCAL_REF="refs/heads/$1"
  local REMOTE_REF="refs/remotes/origin/$1"

  if ! git show-ref --verify --quiet "${LOCAL_REF}"; then
    return 0
  fi
  # Commits that are on another branch of origin count as pushed.
  if git show-ref --verify --quiet "${REMOTE_REF}" \
    && git merge-base "${LOCAL_REF}" "refs/remotes/origin/${BRANCH_DEFAULT}" >/dev/null \
    && ! git_has_unpushed "${TARGET_BRANCH}"; then
    return 0
  fi

  if [ "${TARGET_BRANCH}" != "${BRANCH_DEFAULT}" ]; then
    git_check_related "${LOCAL_REF}" "${TARGET_BRANCH}"
    echo "❌ ERROR: Local '${TARGET_BRANCH}' has work that was never pushed. Push it first :"
    echo "   ./scripts/utility/git/branch/${TARGET_BRANCH%%/*}/stop.sh"
    setExit
  fi
  if ! git merge-base "${LOCAL_REF}" "${REMOTE_REF}" >/dev/null; then
    echo "❌ ERROR: Local and origin '${TARGET_BRANCH}' share no history (was it reset on another machine?)."
    echo "   Back up the old history and move to the new one : ./scripts/utility/git/branch/develop/reset.sh"
    setExit
  fi

  # Move them with a merge : cherry-pick cannot take merge commits, and it stops at commits that were moved before.
  # When the branch to move them to is not on origin (a repository that does not use develop) or is from before the reset and cannot be merged, only pushing them as they are is offered.
  if git show-ref --verify --quiet "refs/remotes/origin/${MOVE_BRANCH}"; then
    MOVE_SHA=$(git rev-parse --verify --quiet "refs/heads/${MOVE_BRANCH}" || git rev-parse "refs/remotes/origin/${MOVE_BRANCH}")
    if git merge-base "${MOVE_SHA}" "${LOCAL_REF}" >/dev/null; then
      git_check_overwrite "${MOVE_SHA}" "${MOVE_SHA}...${LOCAL_REF}" "${LOCAL_REF}" "${REMOTE_REF}"
      MOVE_COMMAND="git switch ${MOVE_BRANCH} && git merge -m \"chore: merge ${TARGET_BRANCH} into ${MOVE_BRANCH}\" ${TARGET_BRANCH}"
    fi
  fi

  echo "❌ ERROR: Local '${TARGET_BRANCH}' has commits that were never pushed (up to 10 shown) :"
  git --no-pager log --oneline --no-decorate --max-count=10 "${LOCAL_REF}" --not --remotes=origin
  if [ -n "${MOVE_COMMAND}" ]; then
    # Printed as one line. As separate lines, the next one would run after the one before it failed, and commits that were not moved would be left on no branch.
    echo "   To move them to '${MOVE_BRANCH}' :"
    echo "   ${MOVE_COMMAND} && git switch --no-overwrite-ignore -C ${TARGET_BRANCH} origin/${TARGET_BRANCH}"
  fi
  echo "   To push them as they are :"
  if ! git merge-base --is-ancestor "${REMOTE_REF}" "${LOCAL_REF}"; then
    git_show_sync "${TARGET_BRANCH}"
  fi
  echo "   git push origin ${TARGET_BRANCH}"
  setExit
}

# `git add -A` also adds untracked files and pushes them as they are. Catch names that may be secrets and sizes GitHub rejects.
git_check_files() {
  local FILE
  local FILE_SIZE
  local SIZE_LIMIT=104857600 # 100 MiB
  local SECRET_FILES=()
  local LARGE_FILES=()

  git_check_nested
  # Ignore case in names : keys exported on Windows are often upper case (SERVER.PEM).
  # LC_ALL=C : read in bash 5.1 swallows the separator after the last byte of a name that is not UTF-8 and joins two file names. Neither file would be checked then.
  shopt -s nocasematch
  while IFS= LC_ALL=C read -r -d '' FILE; do
    if [ ! -f "${FILE}" ] || [ -L "${FILE}" ]; then
      continue
    fi

    FILE_SIZE=$(wc -c < "${FILE}")
    # For a file that Git LFS manages only a pointer is committed, so the limit does not apply.
    if [ "${FILE_SIZE:-0}" -gt "${SIZE_LIMIT}" ] \
      && ! { git config --get filter.lfs.clean >/dev/null && [[ "$(git check-attr filter -- "${FILE}")" == *": filter: lfs" ]]; }; then
      LARGE_FILES+=("${FILE}")
    fi

    case "${FILE##*/}" in
    .env.example | .env.sample | .env.dist | .env.template | *.pub) ;;
    .env* | *.env | *.pem | *.key | *.p12 | *.pfx | *.ppk | *.jks | *.keystore | id_rsa* | id_dsa* | id_ecdsa* | id_ed25519* | \
      .netrc | .pgpass | .git-credentials | .credentials.json | credentials.json | client_secret*.json | *service-account*.json | auth.json | \
      prod.decrypt.private.php)
      # A committed file was meant to be pushed. Block only new files, and files taken out with `git rm --cached` that would go back in because .gitignore does not list them.
      if ! git cat-file -e "HEAD:${FILE}" 2>/dev/null || ! git --literal-pathspecs ls-files --error-unmatch -- "${FILE}" >/dev/null 2>&1; then
        SECRET_FILES+=("${FILE}")
      fi
      ;;
    esac
  done < <(git ls-files --others --modified --exclude-standard -z; git diff --cached --name-only --diff-filter=ACMR -z)
  shopt -u nocasematch

  if [ "${#SECRET_FILES[@]}" -gt 0 ]; then
    echo "❌ ERROR: New files may be secrets. Nothing was committed :"
    printf '   %s\n' "${SECRET_FILES[@]}" | sort -u
    echo "   Add files that must not be pushed to .gitignore. If a file is safe to push, commit it by hand and run this script again."
  fi
  if [ "${#LARGE_FILES[@]}" -gt 0 ]; then
    echo "❌ ERROR: Some files are larger than GitHub accepts (over 100 MiB). Nothing was committed :"
    printf '   %s\n' "${LARGE_FILES[@]}" | sort -u
    echo "   Add them to .gitignore or move them to Git LFS, then run this script again."
  fi
  if [ "${#SECRET_FILES[@]}" -gt 0 ] || [ "${#LARGE_FILES[@]}" -gt 0 ]; then
    setExit
  fi
}

# Prints the files that will be written into the work tree (-z). Each argument names what is about to be done :
#   <commit> - switch to it / <base>...<commit> - merge it into the base / <base>..<commit> - rebase the commits in between one by one
# Returns : 0 - compared everything / 1 - an argument could not be compared
git_list_incoming() {
  local TARGET
  local FAILED=0

  for TARGET in "$@"; do
    case "${TARGET}" in
    *...*) git diff --name-only --no-renames --diff-filter=AMT -z "${TARGET}" -- ;;
    *..*) git rev-list --no-merges "${TARGET}" | git diff-tree --stdin -r --no-commit-id --name-only --no-renames --diff-filter=AMT -z ;;
    *) git diff --name-only --no-renames --diff-filter=A -z HEAD "${TARGET}" -- ;;
    esac || FAILED=1
  done
  return "${FAILED}"
}

# Usage : git_list_incoming … | git_list_occupied   # input and output are both -z
# Prints the files of this machine that stand where an incoming file goes. Files of another name are lost in two cases :
#   a file or a link uses the name of a parent folder (`cache/x.txt` comes in and `cache` is a file) → that file
#   a folder uses the name of the incoming file → the ignored files in that folder
git_list_occupied() {
  local FILE
  local PARENT
  local OCCUPANT

  while IFS= LC_ALL=C read -r -d '' FILE; do
    OCCUPANT=""
    PARENT="${FILE}"
    while [ "${PARENT}" != "${PARENT%/*}" ]; do
      PARENT="${PARENT%/*}"
      if [ -L "${PARENT}" ] || { [ -e "${PARENT}" ] && [ ! -d "${PARENT}" ]; }; then
        OCCUPANT="${PARENT}"
      fi
    done
    if [ -n "${OCCUPANT}" ]; then
      printf '%s\0' "${OCCUPANT}"
    elif [ -d "${FILE}" ] && [ ! -L "${FILE}" ]; then
      git --literal-pathspecs ls-files --others --ignored --exclude-standard -z -- "${FILE}"
    elif [ -e "${FILE}" ] || [ -L "${FILE}" ]; then
      printf '%s\0' "${FILE}"
    fi
  done
}

# Usage : git_list_overwrite "<commit|range>" …   # same arguments as git_list_incoming
# Prints, one per line, the files of this machine that would be lost and that .gitignore lists.
# Returns : 0 - checked everything / 1 - could not check
git_list_overwrite() {
  git_list_incoming "$@" | git_list_occupied | git check-ignore --stdin -z | tr '\0' '\n' | sort -u
  # check-ignore exits with 1 when nothing matches.
  case "${PIPESTATUS[*]}" in
  "0 0 0 0 0" | "0 0 1 0 0") return 0 ;;
  *) return 1 ;;
  esac
}

# Usage : git_check_overwrite "<commit|range>" …   # same arguments as git_list_incoming
# Git silently overwrites files that .gitignore lists (.env and the like) with committed ones. `--no-overwrite-ignore` only guards
# branch switches and fast-forwards, not merges and rebases, so stop before the start when such a file is in the way or the check fails.
git_check_overwrite() {
  local LOCAL_FILES

  if ! LOCAL_FILES=$(git_list_overwrite "$@"); then
    echo "❌ ERROR: Stopped, because it could not be checked whether files on this machine that .gitignore lists would be overwritten."
    echo "   Fix the cause shown in the Git message above, then run this script again."
    setExit
  fi
  if [ -z "${LOCAL_FILES}" ]; then
    return 0
  fi

  echo "❌ ERROR: Stopped, because files on this machine that .gitignore lists would be overwritten. The incoming commits have a file or folder of the same name :"
  printf '%s\n' "${LOCAL_FILES}" | sed -e 's/^/   /'
  echo "   Move them somewhere else, run this script again, and put them back when it is done."
  setExit
}

# ----------------------------------------------------------------------------------------------------------------------
# Fetching from origin · Moving between branches
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : BRANCH_DEFAULT=$(git_default_branch)
# origin/HEAD names the remote's default branch. init.defaultBranch only governs `git init`, so it is just the fallback.
git_default_branch() {
  local DEFAULT_BRANCH

  DEFAULT_BRANCH=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  DEFAULT_BRANCH="${DEFAULT_BRANCH#origin/}"
  if [ -z "${DEFAULT_BRANCH}" ]; then
    DEFAULT_BRANCH=$(git config --get init.defaultBranch || echo "main")
  fi

  echo "${DEFAULT_BRANCH}"
}

# Result : BRANCH_DEFAULT holds the default branch name. Every check after this compares with origin as fetched now.
# --no-prune-tags : keeps tags that exist only on this machine, even where fetch.pruneTags makes --prune delete them.
git_fetch_origin() {
  if ! git fetch origin --prune --no-prune-tags; then
    echo "❌ ERROR: Failed to fetch from origin. Nothing was pushed or deleted."
    echo "   Run this script again when origin can be reached."
    setExit
  fi
  echo

  BRANCH_DEFAULT=$(git_default_branch)

  if ! git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_DEFAULT}"; then
    echo "❌ ERROR: There is no remote branch : origin/${BRANCH_DEFAULT}"
    echo "   If origin uses another default branch, update the value saved on this machine : git remote set-head origin --auto"
    setExit
  fi

  if [ "${BRANCH_DEFAULT}" == "${BRANCH_DEVELOP}" ]; then
    echo "❌ ERROR: origin's default branch is '${BRANCH_DEVELOP}'. The production branch (main) and the development branch must differ."
    echo "   Change the default branch to main in the GitHub repository settings, then run : git remote set-head origin --auto"
    setExit
  fi
}

# Usage  : git_switch_branch "develop"
# Return : 0 - on the branch (already there, or switched)
#          1 - cannot proceed safely; the reason is printed and nothing was changed
#          2 - the branch exists neither locally nor on origin; the caller decides what that means
git_switch_branch() {
  local TARGET_BRANCH="$1"
  local CURRENT_BRANCH

  if [ -z "${TARGET_BRANCH}" ] || ! git check-ref-format --branch "${TARGET_BRANCH}" >/dev/null 2>&1; then
    echo "❌ ERROR: Invalid branch name : '${TARGET_BRANCH}'"
    return 1
  fi

  if ! git rev-parse --is-inside-work-tree >/dev/null; then
    echo "❌ ERROR: Not a git work tree : ${PWD}"
    return 1
  fi

  # Check first even when already on the branch : a caller running `git add -A` on unresolved conflicts would commit
  # the <<<<<<< markers, and switching away would leave the operation half-applied on the other branch.
  if git_operation_in_progress; then
    return 1
  fi

  # Empty on a detached HEAD, which is treated as "not on the branch".
  CURRENT_BRANCH=$(git_current_branch)

  if [ "${CURRENT_BRANCH}" == "${TARGET_BRANCH}" ]; then
    echo "✅ Current branch : ${TARGET_BRANCH}"
    echo
    return 0
  fi

  echo "⚠️ Current branch is '${CURRENT_BRANCH:-detached HEAD}', not '${TARGET_BRANCH}'. Switching to '${TARGET_BRANCH}'..."

  # git carries uncommitted changes along, and refuses without touching anything if they would be overwritten.
  if git_has_changes; then
    echo "ℹ️ Uncommitted changes will be carried over to '${TARGET_BRANCH}'."
  fi

  # `git switch` instead of `git checkout` : a file named like the branch cannot turn it into a path restore.
  if git show-ref --verify --quiet "refs/heads/${TARGET_BRANCH}"; then
    if ! git switch --no-overwrite-ignore "${TARGET_BRANCH}"; then
      echo "❌ ERROR: Failed to switch to '${TARGET_BRANCH}'. See the Git message above (files that only this machine has would be overwritten, or another work tree uses it?)."
      return 1
    fi
  elif git show-ref --verify --quiet "refs/remotes/origin/${TARGET_BRANCH}"; then
    if ! git switch --no-overwrite-ignore --track -c "${TARGET_BRANCH}" "origin/${TARGET_BRANCH}"; then
      echo "❌ ERROR: Failed to create '${TARGET_BRANCH}' from 'origin/${TARGET_BRANCH}'. See the Git message above."
      return 1
    fi
  else
    echo "ℹ️ '${TARGET_BRANCH}' exists neither locally nor on origin."
    echo
    return 2
  fi

  # Trust the resulting HEAD, not the exit status alone.
  if [ "$(git_current_branch)" != "${TARGET_BRANCH}" ]; then
    echo "❌ ERROR: HEAD is not on '${TARGET_BRANCH}' after switching"
    return 1
  fi

  echo "✅ Switched to '${TARGET_BRANCH}'"
  echo
  return 0
}

# Usage  : git_update_from_origin "<branch>"   # after switching to it
# Fast-forwards when behind, leaves commits that only this machine has, and stops when the two have diverged.
git_update_from_origin() {
  local TARGET_BRANCH="$1"
  local REMOTE_REF="refs/remotes/origin/$1"
  local COMMIT_COUNT

  if ! git show-ref --verify --quiet "${REMOTE_REF}"; then
    echo "ℹ️ origin has no '${TARGET_BRANCH}' yet. ${TARGET_BRANCH%%/*}/stop.sh pushes it."
    echo
    return 0
  fi

  if git merge-base --is-ancestor "${REMOTE_REF}" HEAD; then
    COMMIT_COUNT=$(git rev-list --count "${REMOTE_REF}..HEAD")
    if [ "${COMMIT_COUNT}" -gt 0 ]; then
      echo "ℹ️ ${COMMIT_COUNT} commit(s) are not pushed yet. ${TARGET_BRANCH%%/*}/stop.sh pushes them."
    else
      echo "✅ Same as origin/${TARGET_BRANCH}"
    fi
    echo
    return 0
  fi

  # Check first, so that the commands printed below can be run as they are without overwriting files that .gitignore lists.
  git_check_overwrite "HEAD...${REMOTE_REF}"

  if ! git merge-base --is-ancestor HEAD "${REMOTE_REF}"; then
    echo "❌ ERROR: '${TARGET_BRANCH}' has diverged from origin. Each side has commits the other lacks; combine them, then run this script again :"
    git_show_sync "${TARGET_BRANCH}"
    setExit
  fi

  # Not `git pull` : its result depends on pull.rebase, and it would combine diverged histories without asking.
  if ! git merge --ff-only --no-overwrite-ignore "${REMOTE_REF}"; then
    echo "❌ ERROR: Failed to take the new commits of origin/${TARGET_BRANCH}. See the Git message above."
    git_show_kept
    echo "   If uncommitted changes overlap : git stash -u → run this script again → git stash pop"
    setExit
  fi

  echo "✅ Took the new commits of origin/${TARGET_BRANCH}"
  echo
}

# Usage  : git_sync_branch "<branch>"
# Fast-forwards the local branch to origin. With local-only commits it only tells you and moves nothing.
git_sync_branch() {
  local LOCAL_REF="refs/heads/$1"
  local REMOTE_REF="refs/remotes/origin/$1"

  if ! git show-ref --verify --quiet "${LOCAL_REF}" || ! git show-ref --verify --quiet "${REMOTE_REF}" \
    || [ "$(git rev-parse "${LOCAL_REF}")" == "$(git rev-parse "${REMOTE_REF}")" ]; then
    return 0
  fi

  if ! git merge-base --is-ancestor "${LOCAL_REF}" "${REMOTE_REF}"; then
    echo "⚠️ Local '$1' was not updated from origin because it has commits that were never pushed : git log origin/$1..$1"
  elif [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" != "${LOCAL_REF}" ]; then
    git_move_branch "$1" "${REMOTE_REF}"
  elif ! git merge --quiet --ff-only --no-overwrite-ignore "${REMOTE_REF}"; then
    echo "⚠️ Failed to update local '$1' from origin. See the Git message above."
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Saving ( stop.sh )
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_commit_all "<branch>"   # after switching to it
git_commit_all() {
  local TODAY
  TODAY=$(date "+%Y-%m-%d")
  local COMMIT_MESSAGE="chore: save work in progress from ${HOSTNAME} (${TODAY})"

  if ! git_has_changes; then
    echo "✅ No changes to commit. Pushing any commits that are not on origin yet."
    echo
    return 0
  fi

  git_check_files

  echo "📦 Saving changes to $1..."
  echo

  if ! git add -A || ! git commit -m "${COMMIT_MESSAGE}"; then
    echo "❌ ERROR: Commit failed"
    setExit
  fi
  echo
}

# Usage  : git_push_branch "<branch>"   # on that branch, after git_fetch_origin
git_push_branch() {
  local REMOTE_REF="refs/remotes/origin/$1"
  local REMOTE_SHA

  git_check_related HEAD "$1"

  if git show-ref --verify --quiet "${REMOTE_REF}" && ! git merge-base --is-ancestor "${REMOTE_REF}" HEAD; then
    if git merge-base HEAD "${REMOTE_REF}" >/dev/null; then
      # Usually work that another machine pushed and this one has not pulled yet.
      git_check_overwrite "HEAD...${REMOTE_REF}"
      echo "❌ ERROR: Not pushed — origin/$1 has commits that this machine does not have (up to 10 shown) :"
      git --no-pager log --oneline --no-decorate --max-count=10 "HEAD..${REMOTE_REF}"
      echo "   Combine them, then run this script again :"
      git_show_sync "$1"
    else
      REMOTE_SHA=$(git rev-parse "${REMOTE_REF}")
      echo "❌ ERROR: Not pushed — origin/$1 is older than the reset of '${BRANCH_DEFAULT}'. Back it up and replace it :"
      echo "   git branch --force --no-track backup/${1//\//-}-$(git rev-parse --short "${REMOTE_SHA}") ${REMOTE_SHA} && git push --force-with-lease=$1:${REMOTE_SHA} -u origin $1"
    fi
    setExit
  fi

  # No force push. If another machine pushed after the fetch, this is refused instead of overwriting that work.
  # Both names are spelled out. With only one, push.default can send it to another branch that this one tracks, such as main.
  if ! git push --no-follow-tags -u origin "refs/heads/$1:refs/heads/$1"; then
    echo "❌ ERROR: Push failed. Your work is committed on this machine only."
    echo "   Fix the cause in the Git message above, then run this script again."
    setExit
  fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Merging · Backups
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_merge_detached "<base>" "<commit to merge>" "<commit message>" "--no-ff|--ff"
# Result : MERGED_SHA holds the merged commit. The merge happens on a detached HEAD at the base, so no local branch moves.
#          Local branches move only after the push. A failure or an interruption leaves no half-merged branch behind.
# Return : 0 - merged / 1 - not merged; the merge was aborted and HEAD is back on the starting branch
git_merge_detached() {
  MERGED_SHA=""

  # When two merges run in a row, keep the first value.
  if [ -z "${BRANCH_START}" ]; then
    BRANCH_START=$(git_current_branch || git rev-parse HEAD)
  fi

  if ! git switch --quiet --no-overwrite-ignore --detach "$1"; then
    git_return_to_start
    return 1
  fi

  # directoryRenames : when one side renamed a folder, Git moves new files of the other side into that folder. Turned off so that it never writes to a place that git_check_overwrite did not check.
  if ! git -c merge.directoryRenames=false merge "$4" --no-overwrite-ignore -m "$3" "$2"; then
    if git rev-parse --verify --quiet MERGE_HEAD >/dev/null; then
      git merge --abort
    fi
    git_return_to_start
    # Every caller starts without uncommitted changes. When Git meets a folder it cannot write to or a filter that fails (Git LFS), it stops and leaves the files it wrote before.
    if git_has_changes; then
      echo "⚠️ Git left files of an unfinished merge. Check them, then delete or restore them :"
      git status --short --untracked-files=normal | sed 's/^/   /'
    fi
    return 1
  fi

  MERGED_SHA=$(git rev-parse HEAD)
}

# Goes back to the branch where the script started. Commits made on the detached HEAD were not pushed and are dropped. If that fails, it prints the command and returns 1.
git_return_to_start() {
  local RETURN_TARGET="${BRANCH_START}"
  local SWITCH_OPTIONS=()
  BRANCH_START=""

  if [ -z "${RETURN_TARGET}" ]; then
    return 0
  fi

  if ! git show-ref --verify --quiet "refs/heads/${RETURN_TARGET}"; then
    SWITCH_OPTIONS=(--detach)
  fi
  if ! git switch --quiet "${SWITCH_OPTIONS[@]}" "${RETURN_TARGET}"; then
    echo "⚠️ Could not go back to the branch where you started. Fix the cause in the Git message above, then switch : git switch ${SWITCH_OPTIONS[*]:+--detach }$(git_quote "${RETURN_TARGET}")"
    return 1
  fi
}

# Usage  : git_leave_on "<branch>"   # switch to it once the push and the local cleanup are done
# The work is already done, so a failed switch (another work tree uses the branch) is only reported, not treated as an error.
git_leave_on() {
  local SWITCH_TARGET=("$1")

  BRANCH_START=""
  # Without a local copy, create it from origin. Git cannot choose by itself when there are several remotes, so name it.
  if ! git show-ref --verify --quiet "refs/heads/$1"; then
    SWITCH_TARGET=(--track -c "$1" "origin/$1")
  fi

  if ! git switch --quiet --no-overwrite-ignore "${SWITCH_TARGET[@]}"; then
    echo "ℹ️ Everything is done, but switching to '$1' failed. See the Git message above."
    echo
  fi
}

# Usage  : git_current_branch   # prints the name of the current branch. Prints nothing and returns 1 when not on a branch
# `git symbolic-ref --short` is not used, because it prints heads/<name> when a tag has the same name.
git_current_branch() {
  local HEAD_REF
  HEAD_REF=$(git symbolic-ref --quiet HEAD 2>/dev/null) && echo "${HEAD_REF#refs/heads/}"
}

# Usage  : git_list_detached   # prints the folder of every work tree that is not on a branch, one per line. This folder can be among them
git_list_detached() {
  git worktree list --porcelain | LC_ALL=C awk '/^worktree /{dir = substr($0, 10)} $0 == "detached" {print dir}'
}

# Usage  : git_paused_branch "<folder>"   # prints the branch that the unfinished rebase · bisect of that work tree returns to. Prints nothing when there is none
git_paused_branch() {
  (
    cd "$1" 2>/dev/null || exit
    for GIT_STATE in rebase-merge/head-name rebase-apply/head-name BISECT_START; do
      cat "$(git rev-parse --git-path "${GIT_STATE}" 2>/dev/null)" 2>/dev/null
    done
  ) | sed -e 's#^refs/heads/##' -e 1q
}

# Usage  : git_worktree_of "<branch>"   # prints the folder of another work tree that has it checked out, nothing when there is none
# During a rebase · bisect the list shows no branch, but the work tree returns to it at the end, so it counts as using that branch.
git_worktree_of() {
  local WORKTREE_PATH

  if [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" == "refs/heads/$1" ]; then
    return 0
  fi

  WORKTREE_PATH=$(git worktree list --porcelain | LC_ALL=C awk -v ref="branch refs/heads/$1" '/^worktree /{dir = substr($0, 10)} $0 == ref {print dir; exit}')
  if [ -n "${WORKTREE_PATH}" ]; then
    echo "${WORKTREE_PATH}"
    return 0
  fi
  git_list_detached | while IFS= LC_ALL=C read -r WORKTREE_PATH; do
    if [ "$(git_paused_branch "${WORKTREE_PATH}")" == "$1" ]; then
      echo "${WORKTREE_PATH}"
      break
    fi
  done
}

# Usage  : git_move_branch "<branch>" "<commit>"   # when HEAD is not on that branch
# Moves the local branch and makes it track the same branch on origin. The caller makes sure no commit is lost (merged · backed up).
git_move_branch() {
  local WORKTREE_PATH

  # Moving a branch that another work tree uses makes every file in that folder look changed. Older Git (seen with 2.34) does not refuse it.
  WORKTREE_PATH=$(git_worktree_of "$1")
  if [ -d "${WORKTREE_PATH}" ]; then
    # `git reset --keep` silently overwrites ignored files in that folder. `git switch -C` does the same job and can be told to refuse instead.
    echo "⚠️ Local '$1' was not moved because another work tree uses it. To update it from origin, run (uncommitted changes stay) :"
    if git show-ref --verify --quiet "refs/remotes/origin/$1"; then
      echo "   git -C $(git_quote "${WORKTREE_PATH}") switch --no-overwrite-ignore -C $1 origin/$1"
    else
      echo "   git -C $(git_quote "${WORKTREE_PATH}") switch --no-overwrite-ignore -C $1 $2"
    fi
    return 0
  elif [ -n "${WORKTREE_PATH}" ]; then
    echo "⚠️ The folder of the work tree that used the local '$1' branch is gone. To remove what Git still has on record and move the branch, run :"
    echo "   git worktree remove $(git_quote "${WORKTREE_PATH}") && git branch --force $1 $2"
    return 0
  fi

  if ! git branch --quiet --force --no-track "$1" "$2"; then
    echo "⚠️ Failed to move local '$1'. See the Git message above."
    return 0
  fi

  if git show-ref --verify --quiet "refs/remotes/origin/$1"; then
    git branch --quiet --set-upstream-to="origin/$1" "$1"
  fi
}

# Usage  : git_show_unrelated "<ref>" …   # last commit and file differences of refs that share no history with the default branch
git_show_unrelated() {
  local ref
  local DEFAULT_REF="refs/remotes/origin/${BRANCH_DEFAULT}"

  if [ "$#" -eq 0 ]; then
    return 0
  fi

  echo "⚠️  These branches share no history with 'origin/${BRANCH_DEFAULT}' (left over from an earlier reset?) :"
  for ref in "$@"; do
    echo "   ${ref#refs/} : $(git log -1 --date=short --format='%h (%ad) %an - %s' "${ref}")"
    if git diff --quiet "${DEFAULT_REF}" "${ref}"; then
      echo "   └─ same files as 'origin/${BRANCH_DEFAULT}'"
    else
      echo "   └─ differs from 'origin/${BRANCH_DEFAULT}' : $(git diff --shortstat "${DEFAULT_REF}" "${ref}")"
    fi
  done
  echo "   They are kept as backup/ branches on this machine before the move, so their commits stay recoverable."
  echo
}

# Usage  : git_backup_ref "<ref>" "<name>"   # creates the local branch backup/<name>-<short SHA>
# The short SHA in the name makes the backup idempotent; local and origin at the same commit share one.
git_backup_ref() {
  local BACKUP_BRANCH
  BACKUP_BRANCH="backup/$2-$(git rev-parse --short "$1")"

  if git show-ref --verify --quiet "refs/heads/${BACKUP_BRANCH}"; then
    echo "✔ Backup already exists : ${BACKUP_BRANCH}"
  elif git branch --no-track "${BACKUP_BRANCH}" "$1"; then
    echo "✔ Backed up to local branch : ${BACKUP_BRANCH}"
  else
    echo "❌ ERROR: Failed to back up : $1"
    setExit
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Confirmation · Output
# ----------------------------------------------------------------------------------------------------------------------

# Usage  : git_quote "<text>"   # text for a command that is printed. Put in single quotes when it has characters that the shell reads differently
# Branch names can contain characters such as & ; # $( ). Printed as they are, the command deletes another branch, or part of the name runs as a command.
git_quote() {
  case "$1" in
  "" | -* | *[!A-Za-z0-9_./@:+-]*) printf "'%s'\n" "$(printf '%s' "$1" | LC_ALL=C sed "s/'/'\\\\''/g")" ;;
  *) printf '%s\n' "$1" ;;
  esac
}

# Usage  : git_label "<ref>"   # branch name for a command that is printed. Becomes heads/<name> when a tag has the same name
git_label() {
  git_quote "$(git rev-parse --abbrev-ref "$1")"
}

# The state compared before and after the menu : HEAD · tips of the local branches and of origin · uncommitted changes
# New files are listed one by one, not per folder (all). Per folder, another file in a folder that was new already would go unnoticed.
# Tags are left out. Snapshot tags added on a schedule (wip/*) have nothing to do with the work of these scripts.
git_state() {
  git symbolic-ref --quiet HEAD
  git rev-parse HEAD
  git for-each-ref --format='%(refname) %(objectname)' refs/heads/ refs/remotes/origin/
  git status --porcelain --untracked-files=all
}

# Usage  : git_confirm ["<output of git_state>"]
# Called after showing what will happen. Returns only when "continue" was chosen.
# When other menus come before this one, pass the state from before the first of them. Otherwise a change made while choosing goes unnoticed.
git_confirm() {
  local num
  local MENU_CONFIRMED=""
  local STATE_SHOWN
  STATE_SHOWN="${1:-$(git_state)}"

  PS3="Menu: "
  select num in "continue" "exit"; do
    case "${REPLY}" in
    1)
      MENU_CONFIRMED="yes"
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

  # A menu closed by the end of the input (EOF) is not a confirmation.
  if [ "${MENU_CONFIRMED}" != "yes" ]; then
    echo
    echo "[ ERROR ] Not confirmed. No branch or commit was changed."
    setExit
  fi

  # What an editor's background fetch or another session changed while the menu was open is not in the list shown above. Do not merge or delete it unseen.
  if [ "$(git_state)" != "${STATE_SHOWN}" ]; then
    echo
    echo "❌ ERROR: Branches or files changed while the menu was open. This script changed no branch or commit. Run it again to see the current state."
    setExit
  fi
  echo
}

# Usage  : git_show_sync "<branch>"   # prints the commands that combine a branch with its diverged origin
# When the commits of this machine include a merge, merge again. A rebase silently drops what was edited while merging.
# --fork-point : after another machine rewrote the history (main/rebase.sh), commits that were on the old origin do not count as local ones.
# --autostash  : a rebase does not start while there are uncommitted changes. This puts them aside and brings them back.
# With files taken out of Git (git rm --cached), commit first and merge. A stash would track them again, and a rebase starts from the commit of origin, which overwrites the file and then deletes it.
# Printed as one line. As separate lines, when the branch cannot be switched (another work tree uses it, for example), the next command would rebase the current branch.
git_show_sync() {
  local LOCAL_REF="refs/heads/$1"
  local REMOTE_REF="refs/remotes/origin/$1"
  local BASE_SHA
  local SWITCH_COMMAND=""
  BASE_SHA=$(git merge-base --fork-point "${REMOTE_REF}" "${LOCAL_REF}" || git merge-base "${REMOTE_REF}" "${LOCAL_REF}")

  if [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" != "${LOCAL_REF}" ]; then
    SWITCH_COMMAND="git switch $1 && "
  fi
  if [ -n "$(git_list_kept HEAD)" ]; then
    echo "   You took files out of Git (git rm --cached). This command first commits what is staged (and .gitignore, if you changed it) :"
    SWITCH_COMMAND="$(git_kept_command) && ${SWITCH_COMMAND}"
  fi
  if [ "$(git rev-list --merges --count "${BASE_SHA}..${LOCAL_REF}")" -gt 0 ] || [ -n "$(git_list_kept "${REMOTE_REF}")" ]; then
    echo "   ${SWITCH_COMMAND}git merge --autostash -m \"chore: merge origin/$1 into $1\" origin/$1"
  else
    echo "   ${SWITCH_COMMAND}git pull --rebase --autostash origin $1"
  fi
}

# Usage  : git_show_commits "<range>"   # to leave out several branches : "<commit>" --not "<commit to leave out>" …
git_show_commits() {
  local COMMIT_COUNT
  COMMIT_COUNT=$(git rev-list --count "$@")

  git --no-pager log --oneline --no-decorate --max-count=20 "$@"
  if [ "${COMMIT_COUNT}" -gt 20 ]; then
    echo "… ${COMMIT_COUNT} in total"
  fi
  echo
}

# Usage  : git_show_log ["<branch>"]
git_show_log() {
  echo "ℹ️ Latest commits"
  echo

  git --no-pager log -5 --graph --date=short --pretty=format:'%C(auto)%h %Cgreen(%ad)%Creset %s %C(bold blue)<%an>%Creset%C(auto)%d%Creset' "${1:-HEAD}"
  echo
}
