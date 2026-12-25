#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Main - Clear
# ----------------------------------------------------------------------------------------------------------------------
# Ask which of the remaining branches to merge, then reset the history of the default branch to one commit.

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

  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

    # >>>> Platform
    if [ "${PLATFORM_TYPE}" == "Linux" ]; then
      # ------------------------------------------------------------------------------------------------------------------
      # Platform - Linux - Ubuntu
      # ------------------------------------------------------------------------------------------------------------------

      # >>>> User
      echo ">>>> Linux - Users"
      echo

      # A git utility never edits sudoers: it cannot tell a deploy's leftover from a file an administrator placed.
      if [ -e "/etc/sudoers.d/${USER}" ]; then
        echo "[ WARN ] /etc/sudoers.d/${USER} exists - if it is a leftover of an interrupted deploy, inspect it and remove it by hand"
        echo
      fi

    elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
      # ------------------------------------------------------------------------------------------------------------------
      # Platform - Mac - MacOS
      # ------------------------------------------------------------------------------------------------------------------

      # >>>> Files
      # Before the checks, so that Finder metadata does not count as an uncommitted change.
      find "${PROJECT_PATH}" -name ".DS_Store" -type f -exec rm -f {} \;

    elif [ "${PLATFORM_TYPE}" == "Windows" ]; then
      # ------------------------------------------------------------------------------------------------------------------
      # Platform - Windows - WSL2
      # ------------------------------------------------------------------------------------------------------------------

      # >>>> Files
      # No specific Windows cleanup commands are provided in the base scripts, so leaving this empty for now.
      echo

    else
      echo "Please check Operating System"
      setExit
    fi

  fi
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME} - Git - Preflight"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # Runs before anything is changed, so a failed check leaves both the work tree and the history untouched.
  # Sets the values used by setUtility :
  #   BRANCH_NAME               - the branch this script resets (main/clear.sh → main)
  #   BRANCH_TEMP               - the temporary branch used while merging and making the reset commit
  #   BRANCH_SHA                - tip of the local main; origin/main when there is no local one
  #   BRANCH_REMOTE_SHA         - tip of origin/main at fetch time; the value --force-with-lease expects
  #   BRANCH_DEVELOP_REMOTE_SHA - tip of origin/develop at fetch time; empty when it does not exist
  #   BRANCH_CHOSEN             - refs chosen to be merged before the reset
  #   BRANCH_BACKUPS            - develop refs that move without a merge; they are backed up first
  local ref
  local STATE_SHOWN
  local COMMIT_COUNT
  local STASH_COUNT
  local REST_REFS=()
  BRANCH_NAME="main"
  BRANCH_TEMP="temp_branch"
  BRANCH_CHOSEN=()
  BRANCH_BACKUPS=()

  git_check_repository
  git_fetch_origin

  # This script only rewrites the default branch; rewriting another one would leave origin/HEAD on the old history.
  if [ "${BRANCH_DEFAULT}" != "${BRANCH_NAME}" ]; then
    echo "❌ ERROR: origin's default branch is '${BRANCH_DEFAULT}'. This script resets '${BRANCH_NAME}' only."
    echo "   Check it with : git remote set-head origin --auto && git symbolic-ref refs/remotes/origin/HEAD"
    setExit
  fi

  # Git cannot create backup/<name> while a branch named backup exists.
  if git show-ref --verify --quiet "refs/heads/backup"; then
    echo "❌ ERROR: The branch 'backup' stands in the way of the 'backup/' branches. Rename it, then run this script again : git branch -m backup <new name>"
    setExit
  fi

  # When an earlier run was cut off, its temporary branch is still there.
  if git show-ref --verify --quiet "refs/heads/${BRANCH_TEMP}" || [ "$(git_current_branch)" == "${BRANCH_TEMP}" ]; then
    git_clear_show_recovery
    setExit
  fi

  # The reset commits the whole work tree (git add -A). Uncommitted work carried over from another branch must not mix in,
  # so outside the default branch the work tree has to be clean. setUtility switches to the default branch, after the confirmation.
  if [ "$(git_current_branch)" != "${BRANCH_NAME}" ]; then
    git_check_clean
  fi

  BRANCH_REMOTE_SHA=$(git rev-parse "refs/remotes/origin/${BRANCH_NAME}")
  BRANCH_DEVELOP_REMOTE_SHA=$(git rev-parse --verify --quiet "refs/remotes/origin/${BRANCH_DEVELOP}")
  BRANCH_SHA=$(git rev-parse --verify --quiet "refs/heads/${BRANCH_NAME}" || echo "${BRANCH_REMOTE_SHA}")

  # When they share no history (another machine ran the reset), git_check_pushed tells what to do and ends the run.
  if ! git merge-base "${BRANCH_REMOTE_SHA}" "${BRANCH_SHA}" >/dev/null; then
    git_check_pushed "${BRANCH_NAME}"
  fi

  git_check_overwrite "${BRANCH_SHA}" "${BRANCH_SHA}...${BRANCH_REMOTE_SHA}"
  if ! git merge-base --is-ancestor "${BRANCH_REMOTE_SHA}" "${BRANCH_SHA}"; then
    echo "❌ ERROR: 'origin/${BRANCH_NAME}' has commits that local '${BRANCH_NAME}' does not have. Take them first so the reset does not drop work pushed from another machine :"
    git_show_sync "${BRANCH_NAME}"
    setExit
  fi

  # Uncommitted changes are allowed on the default branch only (checked above). A new secret file would be pushed inside the reset commit.
  git_check_files

  # After the reset the other branches share no history with the default branch and cannot be merged. Show them one by one and ask whether to merge now.
  STATE_SHOWN=$(git_state)
  while IFS= LC_ALL=C read -r ref; do
    REST_REFS+=("${ref}")
  done < <(git_flow_list_rest)
  if [ "${#REST_REFS[@]}" -eq 0 ]; then
    echo "✅ No branch is left besides '${BRANCH_NAME}' (backup/ and ${BRANCH_TEMP} not counted)."
  else
    echo "ℹ️ Going through the branches that are left besides '${BRANCH_NAME}' (without backup/ and ${BRANCH_TEMP}). No branch or commit changes until you pick 'continue' at the end."
  fi
  # Publishing the temporary branch of an earlier run from an editor leaves this. It has the name that this script uses, so it is not offered for merging.
  if git show-ref --verify --quiet "refs/remotes/origin/${BRANCH_TEMP}"; then
    echo "⚠️ origin has a branch '${BRANCH_TEMP}'. This script uses that name for a moment, so the branch is left alone without asking. Look at it, and delete it if you do not need it :"
    echo "   git log --oneline $(git_label "refs/remotes/origin/${BRANCH_NAME}")..$(git_label "refs/remotes/origin/${BRANCH_TEMP}") --"
    echo "   git push --force-with-lease=${BRANCH_TEMP}:$(git rev-parse "refs/remotes/origin/${BRANCH_TEMP}") origin --delete refs/heads/${BRANCH_TEMP}"
  fi
  echo
  git_flow_show_detached
  for ref in "${REST_REFS[@]}"; do
    git_flow_review "${ref}"
  done

  echo "⚠️  This cleans local artifacts (scripts/_project.sh), replaces the history of '${BRANCH_NAME}' with a single commit,"
  echo "   force-pushes it to origin, and moves '${BRANCH_DEVELOP}' to that commit if it exists."
  echo "   On Linux it also empties the trash of this machine (~/.local/share/Trash)."
  echo "   Version tags (v*) are not deleted, so the old history they point to stays on origin."
  if [ "${#REST_REFS[@]}" -gt 0 ]; then
    echo "   This is what happens to the branches that are left :"
    for ref in "${REST_REFS[@]}"; do
      git_clear_show_choice "${ref}"
    done
  fi
  COMMIT_COUNT=$(git rev-list --count "${BRANCH_SHA}" --not --remotes=origin)
  if [ "${COMMIT_COUNT}" -gt 0 ]; then
    echo "   Unpushed commits on '${BRANCH_NAME}' will be included in the reset commit (${COMMIT_COUNT}, up to 10 shown) :"
    git --no-pager log --oneline --no-decorate --max-count=10 "${BRANCH_SHA}" --not --remotes=origin | sed 's/^/     /'
  fi
  if git_has_changes; then
    echo "   Uncommitted changes on '${BRANCH_NAME}' will be included in the reset commit :"
    git status --short --untracked-files=normal | sed 's/^/     /'
  fi
  STASH_COUNT=$(git stash list | grep -c '.')
  if [ "${STASH_COUNT}" -gt 0 ]; then
    echo "   Changes put aside with git stash (${STASH_COUNT}) are not included and stay as they are : git stash list"
  fi
  echo
  git_confirm "${STATE_SHOWN}"

  # >>>> Directory
  # After the confirmation, so a failed check or `exit` leaves the work tree untouched.
  if [ -f "${PROJECT_PATH}/scripts/_project.sh" ]; then
    source "${PROJECT_PATH}/scripts/_project.sh"
  else
    echo "Please check a file : ./scripts/_project.sh"; setExit
  fi

  # >>>> Trash
  # Last, because scripts/_project.sh can still end the run. What was in the trash does not come back.
  if [ "${PLATFORM_TYPE}" == "Linux" ] && [ -d "${HOME}/.local/share/Trash" ]; then
    rm -rf "${HOME:?}/.local/share/Trash/"*
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # setProject sets every BRANCH_* value. The four below are set here, and the git_clear_* functions use them too :
  #   START_INDEX - commit with what was staged at the start. Keeps a file taken out with `git rm --cached` from coming back when the run is undone
  #   START_SHA   - commit with the files from the start
  #   START_FILES - changes that did not go into that commit when it started on the default branch (usually none). Anything else after going back is a half-written file
  #   MERGED_SHA  - last commit that this script made on the temporary branch
  local ref
  local num
  local TODAY
  TODAY=$(date "+%Y-%m-%d")
  local FLOW_BRANCH
  local START_INDEX
  local START_SHA=""
  local START_FILES=""
  local MERGE_SHA
  local MERGE_SHAS=()
  local MERGED_SHA
  local REMOTE_SHA
  local RESET_SHA
  local COMMIT_OPTIONS=()
  local PUSH_OPTIONS=()
  local PUSH_REFS=()
  local DELETE_BRANCHES=()

  # Empty or clashing branch names (setProject skipped or removed) must not reach the destructive steps.
  if [ -z "${BRANCH_NAME}" ] || [ -z "${BRANCH_DEVELOP}" ] || [ -z "${BRANCH_TEMP}" ] || [ -z "${BRANCH_REMOTE_SHA}" ] \
    || [ "${BRANCH_NAME}" != "${BRANCH_DEFAULT}" ] || [ "${BRANCH_NAME}" == "${BRANCH_DEVELOP}" ]; then
    echo "❌ ERROR: Branch variables are empty or clash. setProject must run before setUtility."
    setExit
  fi

  # 1. Back up the commits that would be left on no branch after the reset, and move to the default branch
  #    The commits to merge are fixed here. When an editor fetches or another session commits after this, commits that were not confirmed are neither merged nor deleted
  for ref in "${BRANCH_CHOSEN[@]}"; do
    MERGE_SHAS+=("$(git rev-parse "${ref}")")
  done
  for ref in "${BRANCH_BACKUPS[@]}" "${BRANCH_CHOSEN[@]}"; do
    FLOW_BRANCH=$(git_flow_name "${ref}")
    git_backup_ref "${ref}" "${FLOW_BRANCH//\//-}"
  done
  BRANCH_START=$(git_current_branch || git rev-parse HEAD)
  git_switch_branch "${BRANCH_NAME}" || setExit

  # 2. On a temporary branch, commit the uncommitted changes and merge the chosen branches on top. The local default branch stays as it is until the push is done
  #    The first commit of the temporary branch is START_INDEX, the second one START_SHA. They are made even without changes, and a run that fails or is cut off goes back to them
  if [ "${BRANCH_START}" == "${BRANCH_NAME}" ]; then
    # Look again right before the commit, including files that appeared while the menu was open.
    git_check_files
  fi
  START_INDEX=$(git write-tree) && START_INDEX=$(git commit-tree -p HEAD -m "chore: save work in progress from ${HOSTNAME} (${TODAY})" "${START_INDEX}")
  MERGED_SHA=$(git rev-parse HEAD)
  if [ -z "${START_INDEX}" ] || ! git switch --quiet -c "${BRANCH_TEMP}"; then
    echo "❌ ERROR: The temporary branch could not be created, so the reset was cancelled."
    if git_return_to_start; then
      echo "   The branches and files on this machine are as they were at the start, except what the local cleanup deleted."
    fi
    setExit
  fi
  # Started from another branch, there is nothing to commit (checked by setProject). Files that only the .gitignore of that branch lists (.env and so on) look like new files here, so they are not taken.
  if git reset --quiet --soft "${START_INDEX}" && MERGED_SHA="${START_INDEX}" \
    && { [ "${BRANCH_START}" != "${BRANCH_NAME}" ] || git add -A; } \
    && git commit --quiet --allow-empty -m "chore: save work in progress from ${HOSTNAME} (${TODAY})"; then
    START_SHA=$(git rev-parse HEAD)
    MERGED_SHA="${START_SHA}"
    if [ "${BRANCH_START}" == "${BRANCH_NAME}" ]; then
      START_FILES=$(git status --porcelain --untracked-files=all)
    fi
  else
    echo "❌ ERROR: The commit failed, so the reset was cancelled."
    git_clear_restore
    setExit
  fi

  for num in "${!BRANCH_CHOSEN[@]}"; do
    FLOW_BRANCH=$(git_flow_name "${BRANCH_CHOSEN[num]}")
    MERGE_SHA="${MERGE_SHAS[num]}"
    echo "🔀 Merging ${FLOW_BRANCH}..."
    git_clear_check_temp
    # directoryRenames is off for the same reason as in git_merge_detached.
    if ! git -c merge.directoryRenames=false merge --no-ff --no-overwrite-ignore -m "chore: merge ${FLOW_BRANCH} into ${BRANCH_NAME}" "${MERGE_SHA}"; then
      git_clear_refuse_merge "${FLOW_BRANCH}" "${MERGE_SHA}"
    fi
    MERGED_SHA=$(git rev-parse "refs/heads/${BRANCH_TEMP}")
    echo

    # develop is moved, not deleted. A branch that another work tree uses cannot be deleted and stays. Only a side whose commits are all in the merged commit is deleted.
    if [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ] || [ -n "$(git_worktree_of "${FLOW_BRANCH}")" ]; then
      continue
    fi
    REMOTE_SHA=$(git rev-parse --verify --quiet "refs/remotes/origin/${FLOW_BRANCH}")
    if [ -n "${REMOTE_SHA}" ] && git merge-base --is-ancestor "${REMOTE_SHA}" "${MERGE_SHA}"; then
      PUSH_OPTIONS+=("--force-with-lease=${FLOW_BRANCH}:${REMOTE_SHA}")
      PUSH_REFS+=(":refs/heads/${FLOW_BRANCH}")
    fi
    if git show-ref --verify --quiet "refs/heads/${FLOW_BRANCH}" && git merge-base --is-ancestor "refs/heads/${FLOW_BRANCH}" "${MERGE_SHA}"; then
      DELETE_BRANCHES+=("${FLOW_BRANCH}")
    fi
  done

  # 3. Make a commit without a parent from all of those files. git commit-tree does not follow commit.gpgsign, so it is passed on here
  if [ "$(git config --type=bool --get commit.gpgsign)" == "true" ]; then
    COMMIT_OPTIONS=(-S)
  fi
  git_clear_check_temp
  if ! RESET_SHA=$(git commit-tree "${COMMIT_OPTIONS[@]}" -m "chore: initial reset" "${MERGED_SHA}^{tree}"); then
    echo "❌ ERROR: The reset commit could not be created, so the reset was cancelled."
    git_clear_restore
    setExit
  fi
  echo "✔ Committed every file in one commit : ${RESET_SHA:0:9}"
  echo

  # 4. Push everything at once. If origin moved after the fetch in setProject, the lease refuses the whole push
  PUSH_OPTIONS+=(--atomic --no-follow-tags "--force-with-lease=${BRANCH_NAME}:${BRANCH_REMOTE_SHA}")
  PUSH_REFS+=("${RESET_SHA}:refs/heads/${BRANCH_NAME}")
  if [ -n "${BRANCH_DEVELOP_REMOTE_SHA}" ]; then
    PUSH_OPTIONS+=("--force-with-lease=${BRANCH_DEVELOP}:${BRANCH_DEVELOP_REMOTE_SHA}")
    PUSH_REFS+=("${RESET_SHA}:refs/heads/${BRANCH_DEVELOP}")
  fi
  if ! git push "${PUSH_OPTIONS[@]}" origin "${PUSH_REFS[@]}"; then
    # A push also fails when origin took it and only the answer got lost. Fetch again before undoing, to see whether the reset commit arrived.
    if ! git fetch --quiet origin --prune --no-prune-tags; then
      echo "❌ ERROR: Could not tell whether the push went through (origin cannot be reached). It may have arrived, so nothing was undone and the run stopped on '${BRANCH_TEMP}'."
      echo "   All files are in this folder. Run this script again once origin can be reached. It shows what to do next."
      setExit
    fi
    if ! git merge-base --is-ancestor "${RESET_SHA}" "refs/remotes/origin/${BRANCH_NAME}"; then
      echo "❌ ERROR: The push was rejected, so the reset was cancelled. Nothing was changed on origin."
      git_clear_restore
      echo "   If Git says 'stale info', another machine has just pushed to it. Run again to check those commits too."
      echo "   If it is about permissions or a protected branch, fix the cause and run this script again."
      setExit
    fi
    echo "ℹ️ Git reported an error, but origin has the reset commit. Going on."
  fi
  echo

  # 5. Move the local branches to the new commit. The old tip stays in `git reflog show main`
  if ! git_clear_on_temp; then
    echo "❌ ERROR: The reset and the push are done, but in the meantime something else switched the branch of this folder or committed in it, so this machine was left as it is."
    echo "   When that work is done, switch to the temporary branch and run this script again. It shows what to do next :"
    echo "   git switch --no-overwrite-ignore ${BRANCH_TEMP}"
    setExit
  fi
  git_clear_move "${BRANCH_NAME}" "${RESET_SHA}"
  if [ -n "${BRANCH_DEVELOP_REMOTE_SHA}" ] || git show-ref --verify --quiet "refs/heads/${BRANCH_DEVELOP}"; then
    git_clear_move "${BRANCH_DEVELOP}" "${RESET_SHA}"
  fi
  # Check first that it has moved. If it has not, `git switch` would put the files in the folder back to how they were before the reset.
  if [ "$(git rev-parse "refs/heads/${BRANCH_NAME}")" != "${RESET_SHA}" ] || ! git switch --quiet "${BRANCH_NAME}" || ! git branch --quiet -D "${BRANCH_TEMP}"; then
    echo "❌ ERROR: The reset and the push are done, but this machine could not be moved to the new commit. Fix the cause shown above and run this script again. It shows what to do next."
    setExit
  fi

  # 6. Delete the merged branches. Keep one that got a new commit during the push
  for FLOW_BRANCH in "${DELETE_BRANCHES[@]}"; do
    if ! git merge-base --is-ancestor "refs/heads/${FLOW_BRANCH}" "${MERGED_SHA}"; then
      echo "⚠️ Local '${FLOW_BRANCH}' has new commits that were not merged, so it was not deleted : git log ${MERGED_SHA:0:9}..$(git_label "refs/heads/${FLOW_BRANCH}") --"
    elif git branch --quiet -D "${FLOW_BRANCH}"; then
      echo "✔ Deleted the merged branch : ${FLOW_BRANCH}"
    else
      echo "⚠️ Failed to delete local '${FLOW_BRANCH}'. See the Git message above."
    fi
  done

  echo "✨ The history of [ ${BRANCH_NAME} ] is now one commit"
  echo "   Clean up the old history on every other machine : ./scripts/utility/git/branch/develop/reset.sh"
  echo

  if git_has_changes; then
    echo "ℹ️ There are files that are not committed. They are not in this reset, but will be in the next one that starts on '${BRANCH_NAME}' :"
    git status --short --untracked-files=normal | sed 's/^/   /'
    echo
  fi
  git_flow_show_rest "${MERGED_SHA}" "${RESET_SHA}"
  git_show_log
}

# Usage  : git_clear_find_reset   # when an earlier run stopped after its push, prints "<reset commit> <commit of the temporary branch with those files>"
# The reset commit has no parent and has the same files as one commit of the temporary branch. An ancestor of the temporary branch was made by an earlier reset, not by this one.
# There may be more commits on the temporary branch since the stop, so the search goes back from the last one.
git_clear_find_reset() {
  local COMMIT_SHA

  {
    git for-each-ref --format='%(objectname)' "refs/heads/${BRANCH_NAME}" "refs/remotes/origin/${BRANCH_NAME}" \
      | git rev-list --max-parents=0 --stdin | while IFS= read -r COMMIT_SHA; do
        if ! git merge-base --is-ancestor "${COMMIT_SHA}" "refs/heads/${BRANCH_TEMP}"; then
          echo "root $(git rev-parse "${COMMIT_SHA}^{tree}") ${COMMIT_SHA}"
        fi
      done
    git rev-list --first-parent --max-count=200 --format='temp %T %H' "refs/heads/${BRANCH_TEMP}"
  } | awk '$1 == "root" && !($2 in root) {root[$2] = $3} $1 == "temp" && ($2 in root) {print root[$2], $3; exit}'
}

# Usage  : git_clear_show_recovery   # tells what to do next when an earlier run stopped and left its temporary branch
# The first commit of the temporary branch is what was staged at the start, the second one the files from the start. What follows are merges, or commits that the user added.
# The two cannot be told apart, so all of them go to backup/ before going back. Without any commit yet, what is staged is still as it was at the start and is left alone.
# The command is printed as one line. As separate lines, the next one would run after the one before it failed, and the merged files would stay as uncommitted changes.
git_clear_show_recovery() {
  local TEMP_SHA
  local MAIN_SHA
  local BASE_REF="refs/heads/${BRANCH_NAME}"
  local WORKTREE_PATH
  local START_INDEX=""
  local START_SHA=""
  local MERGED_SHA=""
  local RESET_SHA=""
  local BACK_COMMAND=""

  echo "❌ ERROR: Branch '${BRANCH_TEMP}' is left over from an interrupted run."
  if [ "$(git_current_branch)" != "${BRANCH_TEMP}" ]; then
    WORKTREE_PATH=$(git_worktree_of "${BRANCH_TEMP}")
    if [ -d "${WORKTREE_PATH}" ]; then
      echo "   Another work tree uses it. If no run is in progress there, run this script again in that folder : ${WORKTREE_PATH}"
      return 0
    fi
    # Git still counts a folder that was deleted by hand as using it. The branch can only be used or deleted after that record is gone.
    if [ -n "${WORKTREE_PATH}" ]; then
      BACK_COMMAND="git worktree remove $(git_quote "${WORKTREE_PATH}") && "
    fi
    echo "   Changes that were not committed at that time may exist only there. Switch to it and run this script again; it shows what to do next :"
    echo "   ${BACK_COMMAND}git switch --no-overwrite-ignore ${BRANCH_TEMP}"
    echo "   Look at it, and delete it if you do not need it :"
    echo "   git diff --stat $(git_label "refs/heads/${BRANCH_NAME}") $(git_label "refs/heads/${BRANCH_TEMP}") --"
    echo "   ${BACK_COMMAND}git branch -D ${BRANCH_TEMP}"
    return 0
  fi

  # When two folders use one branch, what one of them commits looks deleted in the other.
  WORKTREE_PATH=$(git_worktree_of "${BRANCH_NAME}")
  if [ -d "${WORKTREE_PATH}" ]; then
    echo "   There is no way back while another work tree uses '${BRANCH_NAME}'. When the work in that folder is done, take the folder off the branch and run this script again :"
    echo "   git -C $(git_quote "${WORKTREE_PATH}") switch --detach"
    return 0
  elif [ -n "${WORKTREE_PATH}" ]; then
    echo "   The folder of the work tree that used '${BRANCH_NAME}' is gone. Remove what Git still has on record and run this script again :"
    echo "   git worktree remove $(git_quote "${WORKTREE_PATH}")"
    return 0
  fi

  TEMP_SHA=$(git rev-parse --verify --quiet "refs/heads/${BRANCH_TEMP}")
  MAIN_SHA=$(git rev-parse --verify --quiet "refs/heads/${BRANCH_NAME}")
  if [ -z "${MAIN_SHA}" ]; then
    # If the local default branch was deleted, `git switch` creates it again from the one on origin.
    BASE_REF="refs/remotes/origin/${BRANCH_NAME}"
  fi
  if [ -z "${TEMP_SHA}" ]; then
    echo "   You are on it, and it has no commit yet. Go back to '${BRANCH_NAME}' and keep the files as they are :"
    echo "   git symbolic-ref HEAD refs/heads/${BRANCH_NAME}"
    return 0
  fi

  read -r RESET_SHA MERGED_SHA < <(git_clear_find_reset)
  if [ -n "${RESET_SHA}" ]; then
    git_clear_show_finish
    return 0
  fi

  # Look for the two commits of this script among those that only the temporary branch has. Without a common history that would be the whole old history, so skip it then.
  if git merge-base "${BASE_REF}" "refs/heads/${BRANCH_TEMP}" >/dev/null; then
    { read -r START_INDEX; read -r START_SHA; } < <(git rev-list --reverse --first-parent --no-merges --grep='^chore: save work in progress from ' "refs/heads/${BRANCH_TEMP}" --not "${BASE_REF}")
  fi

  # The files of the start go on top of the default branch only while it is where it was then (the parent of the first commit). If it has moved, they would take its new commits back.
  if [ -z "${MAIN_SHA}" ] || { [ -n "${START_INDEX}" ] && [ "${MAIN_SHA}" != "$(git rev-parse "${START_INDEX}^")" ]; } \
    || ! git merge-base --is-ancestor "${BASE_REF}" "refs/heads/${BRANCH_TEMP}"; then
    git_check_overwrite "${BASE_REF}"
    echo "   '${BRANCH_NAME}' has moved since then (a commit, a pull or a reset). The files of the start would take its new commits back, so they stay in backup/ and you switch to '${BRANCH_NAME}' :"
    echo "   git branch --force --no-track backup/${BRANCH_TEMP}-${TEMP_SHA:0:9} && git switch --no-overwrite-ignore ${BRANCH_NAME} && git branch -D ${BRANCH_TEMP}"
    if git_has_changes; then
      echo "   Your uncommitted changes come along. If they overlap and Git refuses, commit them on this branch and run this script again."
    fi
    if [ -z "${START_SHA}" ] && ! git merge-base --is-ancestor "${TEMP_SHA}" "${BASE_REF}"; then
      echo "   To take a file out afterwards : git restore --source=${TEMP_SHA:0:9} -- <file>"
    elif [ -n "${START_SHA}" ] && ! git diff --quiet "${START_INDEX}^" "${START_SHA}" --; then
      echo "   To put the uncommitted changes of the start back on '${BRANCH_NAME}', run this next (they come in as uncommitted changes) :"
      echo "   git -c merge.directoryRenames=false merge --squash ${START_SHA:0:9}"
    fi
    return 0
  fi

  if [ "${TEMP_SHA}" != "${START_SHA:-${START_INDEX:-${MAIN_SHA}}}" ]; then
    BACK_COMMAND="git branch --force --no-track backup/${BRANCH_TEMP}-${TEMP_SHA:0:9} && "
  fi
  if [ -n "${START_SHA}" ]; then
    BACK_COMMAND+="git switch --no-overwrite-ignore -C ${BRANCH_TEMP} ${START_SHA:0:9} && "
  fi
  if [ -n "${START_INDEX}" ]; then
    BACK_COMMAND+="git read-tree --reset ${START_INDEX:0:9} && "
  fi
  if [ -n "${START_SHA}" ] && git_has_changes; then
    echo "   There are uncommitted changes now: files of an unfinished merge, files changed since then, or files that only .gitignore of the branch where you started lists. They stay when you go back and go into the next reset, so check them :"
    git status --short --untracked-files=normal | sed 's/^/     /'
    # --staged is needed too. With only the file restored, the command below still sees an uncommitted change and refuses.
    echo "   To get a file back as it was at the start : git restore --source=${START_SHA:0:9} --staged --worktree -- <file>"
  fi
  echo "   You are on it. Go back to '${BRANCH_NAME}' with the files from the start. If commits were made after that, they stay in backup/ :"
  echo "   ${BACK_COMMAND}git symbolic-ref HEAD refs/heads/${BRANCH_NAME} && git branch -D ${BRANCH_TEMP}"
}

# Usage  : git_clear_show_finish   # prints the command that brings this machine to the new history after a run that stopped behind the push. The caller sets TEMP_SHA · MAIN_SHA · MERGED_SHA · RESET_SHA
git_clear_show_finish() {
  local BACK_COMMAND=""
  local MOVE_COMMAND="git switch -C ${BRANCH_NAME} ${RESET_SHA:0:9}"
  local HAS_CHANGES=false

  if git_has_changes; then
    HAS_CHANGES=true
  fi
  if [ -n "${MAIN_SHA}" ] && git merge-base --is-ancestor "${RESET_SHA}" "${MAIN_SHA}"; then
    git_check_overwrite "${MAIN_SHA}"
    echo "   origin already has the reset commit, and the local '${BRANCH_NAME}' is on the new history too. Switch to it."
    MOVE_COMMAND="git switch --no-overwrite-ignore ${BRANCH_NAME}"
    if [ "${TEMP_SHA}" != "${MERGED_SHA}" ]; then
      echo "   Commits made on '${BRANCH_TEMP}' after it stay in backup/. If you need them, switch first and take them over with git cherry-pick : git log ${MERGED_SHA:0:9}..${TEMP_SHA:0:9} --"
      BACK_COMMAND="git branch --force --no-track backup/${BRANCH_TEMP}-${TEMP_SHA:0:9} && "
    fi
  else
    echo "   origin already has the reset commit. This moves your machine to it (your files stay as they are)."
    if [ -n "${MAIN_SHA}" ] && [ -n "$(git rev-list --max-count=1 "${MAIN_SHA}" --not "${MERGED_SHA}" --branches='backup/*')" ]; then
      echo "   Commits made on the local '${BRANCH_NAME}' after it are not in the reset and stay in backup/. If you need them, move first and take them over with git cherry-pick : git log ${MERGED_SHA:0:9}..${MAIN_SHA:0:9} --"
      BACK_COMMAND="git branch --force --no-track backup/${BRANCH_NAME}-${MAIN_SHA:0:9} ${MAIN_SHA:0:9} && "
    fi
    if [ "${TEMP_SHA}" != "${MERGED_SHA}" ]; then
      # Only the branch moves. Putting the files of the reset commit in place and then taking the content of those commits out again would overwrite uncommitted changes.
      echo "   Commits made on '${BRANCH_TEMP}' after it stay in backup/, and what they changed stays on the new '${BRANCH_NAME}' as uncommitted changes."
      HAS_CHANGES=true
      BACK_COMMAND+="git branch --force --no-track backup/${BRANCH_TEMP}-${TEMP_SHA:0:9} && git reset --soft ${RESET_SHA:0:9} && "
    fi
  fi
  echo "   Run :"
  echo "   ${BACK_COMMAND}${MOVE_COMMAND} && git branch -D ${BRANCH_TEMP}"
  if [ "${HAS_CHANGES}" == "true" ]; then
    echo "   If more steps follow below, commit your uncommitted changes before you run them."
  fi
  if git show-ref --verify --quiet "refs/heads/${BRANCH_DEVELOP}" && ! git merge-base --is-ancestor "${RESET_SHA}" "refs/heads/${BRANCH_DEVELOP}"; then
    echo "   The local '${BRANCH_DEVELOP}' is still on the old history. Bring it over next : ./scripts/utility/git/branch/develop/reset.sh"
  fi
  echo
  git_flow_show_rest "${MERGED_SHA}" "${RESET_SHA}"
}

# Usage  : if git_clear_on_temp; then …   # 0 when HEAD is still on the last commit that this script made on the temporary branch
# While merging or pushing, another session can switch branches or commit in the same folder. Undoing without this check would destroy the branch and commits of that session.
git_clear_on_temp() {
  [ "$(git symbolic-ref --quiet HEAD 2>/dev/null)" == "refs/heads/${BRANCH_TEMP}" ] && [ "$(git rev-parse HEAD)" == "${MERGED_SHA}" ]
}

# Usage  : git_clear_check_temp   # called before every step up to the push. If something else got in between, it touches nothing and stops
# Without this, the merge would go into the branch that the other work switched to, and the reset commit would lack the files that were merged before.
git_clear_check_temp() {
  if ! git_clear_on_temp; then
    echo "❌ ERROR: In the meantime something else switched the branch of this folder or committed in it, so nothing was undone. Nothing was pushed."
    echo "   The files from the start are on '${BRANCH_TEMP}'. When that work is done, switch to it and run this script again. It shows the command that goes back :"
    echo "   git switch --no-overwrite-ignore ${BRANCH_TEMP}"
    setExit
  fi
}

# Usage  : git_clear_move "<branch>" "<commit>"   # moves a local branch to the reset commit. A commit that appeared after the confirmation is backed up first
git_clear_move() {
  if git show-ref --verify --quiet "refs/heads/$1" && [ -n "$(git rev-list --max-count=1 "refs/heads/$1" --not "${MERGED_SHA}" --branches='backup/*')" ]; then
    echo "⚠️ Local '$1' got new commits during the run. They are not in this reset : git log ${MERGED_SHA:0:9}..$(git rev-parse --short "refs/heads/$1") --"
    git_backup_ref "refs/heads/$1" "$1"
  fi
  git_move_branch "$1" "$2"
}

# Usage  : git_clear_show_choice "<ref>"   # shows in one line what happens to one of the remaining branches
git_clear_show_choice() {
  local FLOW_BRANCH
  local FLOW_LABEL
  FLOW_BRANCH=$(git_flow_name "$1")
  FLOW_LABEL=$(git rev-parse --abbrev-ref "$1")

  if [[ " ${BRANCH_CHOSEN[*]} " == *" $1 "* ]]; then
    if [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ]; then
      echo "     ${FLOW_LABEL} : merged, then moved to the reset commit (its commits are kept in backup/)"
    elif [ -n "$(git_worktree_of "${FLOW_BRANCH}")" ]; then
      echo "     ${FLOW_LABEL} : merged (not deleted, because another work tree uses it)"
    else
      echo "     ${FLOW_LABEL} : merged, then deleted (its commits are kept in backup/)"
    fi
  elif [[ " ${BRANCH_BACKUPS[*]} " == *" $1 "* ]]; then
    echo "     ${FLOW_LABEL} : not merged, moved to the reset commit (its commits are kept in backup/)"
  elif [ "${FLOW_BRANCH}" == "${BRANCH_DEVELOP}" ]; then
    echo "     ${FLOW_LABEL} : moved to the reset commit"
  else
    echo "     ${FLOW_LABEL} : stays as it is"
  fi
}

# Usage  : git_clear_restore   # after the reason was printed: goes back to the branch where it started, with the files and what was staged as they were at the start, and says how it went
# After a merge the files go back first. Then only the index and HEAD move (the files differ from the commit of the start, so `git switch` cannot do it).
git_clear_restore() {
  local START_BRANCH="${BRANCH_START}"
  local LEFT_FILES=""
  local RESTORE_COMMAND="git restore --source=${START_SHA:0:9} --"
  local RETURNED=true

  git_clear_check_temp
  # If the default branch has moved or another folder uses it, the files of the start are not put on top of it.
  if [ "$(git rev-parse --verify --quiet "refs/heads/${BRANCH_NAME}")" != "$(git rev-parse "${START_INDEX}^")" ] || [ -n "$(git_worktree_of "${BRANCH_NAME}")" ]; then
    echo "❌ ERROR: Something else moved '${BRANCH_NAME}' or started to use it during the run, so nothing was undone, and it stopped on '${BRANCH_TEMP}'. Nothing was pushed."
    echo "   Run this script again. It shows what to do next."
    setExit
  fi
  if [ -n "${START_SHA}" ]; then
    if ! git switch --quiet --no-overwrite-ignore -C "${BRANCH_TEMP}" "${START_SHA}"; then
      echo "❌ ERROR: Files that changed during the run, or that Git left half-written, stand in the way. Nothing was undone, and it stopped on '${BRANCH_TEMP}'. Nothing was pushed."
      echo "   Put those changes aside with git stash and run this script again. It then shows the commands that go back."
      setExit
    fi
    if [ "${START_BRANCH}" == "${BRANCH_NAME}" ]; then
      LEFT_FILES=$(git status --porcelain --untracked-files=all | LC_ALL=C grep -vxF "${START_FILES:-/}")
    fi
  fi
  if ! git read-tree --reset "${START_INDEX}" || ! git symbolic-ref HEAD "refs/heads/${BRANCH_NAME}"; then
    echo "❌ ERROR: What was staged could not be restored, and it stopped on '${BRANCH_TEMP}'. Nothing was pushed. Fix the cause in the Git message above and run this script again. It shows the command that goes back."
    setExit
  fi
  git branch --quiet -D "${BRANCH_TEMP}"
  git_return_to_start || RETURNED=false

  # When it started on another branch, there were no uncommitted changes then (setProject checks that).
  if [ "${START_BRANCH}" != "${BRANCH_NAME}" ]; then
    LEFT_FILES=$(git status --porcelain --untracked-files=normal)
    RESTORE_COMMAND="git restore --"
  fi

  if [ -n "${LEFT_FILES}" ]; then
    echo "   The files below are not as they were at the start: Git left them half-written, or they changed meanwhile. The next run may put them into the reset commit, so check them, then delete or restore them :"
    printf '%s\n' "${LEFT_FILES}" | sed -e 's/^/     /'
    if [ "${RETURNED}" == "false" ]; then
      echo "   Files that only .gitignore of the branch where you started lists (.env and the like) can be among them. Do not delete those."
    fi
    echo "   To restore a file : ${RESTORE_COMMAND} <file>"
  elif [ "${RETURNED}" == "true" ]; then
    echo "   The branches and files on this machine are as they were at the start, except what the local cleanup deleted."
  fi
}

# Usage  : git_clear_refuse_merge "<branch that could not be merged>" "<its commit>"   # cancels the merge, tells how to merge by hand, and ends
git_clear_refuse_merge() {
  local FIRST_COMMAND=""

  # Set before git_clear_restore, which empties BRANCH_START.
  if [ "${BRANCH_START}" != "${BRANCH_NAME}" ]; then
    FIRST_COMMAND="git switch ${BRANCH_NAME} && "
  elif ! git diff --quiet "${START_INDEX}^" "${START_SHA}" --; then
    # Uncommitted changes would keep the merge from starting (a new file of the same name) or come back different from a stash (git rm --cached). Move first to the commit that holds them, which was checked already.
    FIRST_COMMAND="git reset --quiet ${START_SHA:0:9} && "
  fi
  if git rev-parse --verify --quiet MERGE_HEAD >/dev/null; then
    git merge --abort
  fi

  echo "❌ ERROR: '$1' could not be merged, so the reset was cancelled. Nothing was pushed."
  git_clear_restore
  echo "   If it is a conflict, merge it by hand and run this script again. You can also run it again and choose 'do not merge' :"
  if [ "${FIRST_COMMAND}" != "${FIRST_COMMAND#git reset}" ]; then
    echo "   This command first turns your uncommitted changes into a commit (chore: save work in progress …)."
  fi
  echo "   ${FIRST_COMMAND}git -c merge.directoryRenames=false merge --no-ff -m $(git_quote "chore: merge $1 into ${BRANCH_NAME}") ${2:0:9}"
  echo "   → fix the conflicts → git add -u → git commit --no-edit"
  setExit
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
