#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Git - Branch - Main - Clear
# ----------------------------------------------------------------------------------------------------------------------
# Reset the default branch history to a single commit.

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

      # >>>> Files
      if [ -d ~/.local/share/Trash ]; then
        rm -rf ~/.local/share/Trash/*
      fi

    elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
      # ------------------------------------------------------------------------------------------------------------------
      # Platform - Mac - MacOS
      # ------------------------------------------------------------------------------------------------------------------

      # >>>> Files
      # Remove .DS_Store files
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

  # >>>> Git - Preflight
  # Every check and the confirmation run before _project.sh, so a failed check leaves both the work tree
  # and the history untouched.

  # BRANCH_NAME is the work branch deleted after the reset; the reset target is BRANCH_DEFAULT (origin/HEAD).
  BRANCH_NAME="develop"
  BRANCH_TEMP="temp_branch"
  COMMIT_MESSAGE="chore: initial reset"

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

  # Equal names would make step 6 of setUtility delete the freshly pushed default branch instead of develop.
  if [ "${BRANCH_NAME}" == "${BRANCH_DEFAULT}" ]; then
    echo "[ ERROR ] The work branch '${BRANCH_NAME}' is the default branch. It must be a separate branch (develop)."
    setExit
  fi

  # git_switch_branch returns early when already on the default branch, so check here as well :
  # `git add -A` would otherwise commit conflict markers into the reset commit and force-push them.
  if git_operation_in_progress; then
    setExit
  fi

  # The reset commits the whole work tree (git add -A), so uncommitted work carried over from develop
  # would bypass start.sh and be force-pushed inside the reset commit. Only switch from a clean tree.
  if [ "$(git symbolic-ref --quiet --short HEAD 2>/dev/null)" != "${BRANCH_DEFAULT}" ] && [ -n "$(git status --porcelain)" ]; then
    echo "[ ERROR ] Not on '${BRANCH_DEFAULT}' and there are uncommitted changes. Save them first :"
    echo "          ./scripts/utility/git/branch/develop/stop.sh"
    setExit
  fi

  git_switch_branch "${BRANCH_DEFAULT}"
  case $? in
  0) ;;
  2)
    echo "[ ERROR ] There is no '${BRANCH_DEFAULT}' to reset (neither local nor origin)."
    setExit
    ;;
  *) setExit ;;
  esac

  if git show-ref --verify --quiet "refs/heads/${BRANCH_TEMP}"; then
    echo "[ ERROR ] Branch '${BRANCH_TEMP}' already exists. Remove it first : git branch -D ${BRANCH_TEMP}"
    setExit
  fi

  # Empty when the remote branch does not exist yet; --force-with-lease then requires it to stay absent.
  BRANCH_DEFAULT_REMOTE_SHA=$(git rev-parse --verify --quiet "origin/${BRANCH_DEFAULT}")
  if [ -n "${BRANCH_DEFAULT_REMOTE_SHA}" ] && ! git merge-base --is-ancestor "origin/${BRANCH_DEFAULT}" HEAD; then
    echo "[ ERROR ] 'origin/${BRANCH_DEFAULT}' has commits that are not in local '${BRANCH_DEFAULT}'."
    echo "          Pull them first so the reset does not drop work pushed from another machine :"
    echo "          git pull origin ${BRANCH_DEFAULT}"
    setExit
  fi

  # develop is deleted after the reset, so each develop ref must be one of :
  #   merged    - an ancestor of HEAD, nothing is lost
  #   unrelated - no common ancestor (left over from an earlier reset); start.sh cannot merge it either
  # A ref that shares history but has unmerged commits must go through start.sh first.
  BRANCH_UNRELATED_REFS=()
  for ref in "${BRANCH_NAME}" "origin/${BRANCH_NAME}"; do
    git rev-parse --verify --quiet "${ref}" >/dev/null || continue
    git merge-base --is-ancestor "${ref}" HEAD && continue

    if ! git merge-base HEAD "${ref}" >/dev/null; then
      BRANCH_UNRELATED_REFS+=("${ref}")
      continue
    fi

    echo "[ ERROR ] '${ref}' has commits that are not in '${BRANCH_DEFAULT}'."
    echo "          Merge them first : ./scripts/utility/git/branch/develop/start.sh"
    setExit
  done

  if [ "${#BRANCH_UNRELATED_REFS[@]}" -gt 0 ]; then
    echo "⚠️  These refs share no history with '${BRANCH_DEFAULT}' (left over from an earlier reset?) :"
    echo
    for ref in "${BRANCH_UNRELATED_REFS[@]}"; do
      echo "   ${ref} : $(git log -1 --date=short --format='%h (%ad) %an - %s' "${ref}")"
      if git diff --quiet HEAD "${ref}"; then
        echo "   └─ same files as '${BRANCH_DEFAULT}'"
      else
        echo "   └─ differs from '${BRANCH_DEFAULT}' : $(git diff --shortstat HEAD "${ref}")"
      fi
    done
    echo
    echo "   They will be deleted with '${BRANCH_NAME}'. A local backup branch keeps their commits recoverable."
    echo
    PS3="Menu: "
    select num in "backup and continue" "exit"; do
      case "${REPLY}" in
      1)
        for ref in "${BRANCH_UNRELATED_REFS[@]}"; do
          # The short SHA in the name makes the backup idempotent — local and origin at the same commit share one.
          BRANCH_BACKUP="backup/${BRANCH_NAME}-$(git rev-parse --short "${ref}")"
          if git show-ref --verify --quiet "refs/heads/${BRANCH_BACKUP}"; then
            echo "✔ Backup already exists : ${BRANCH_BACKUP}"
          elif git branch "${BRANCH_BACKUP}" "${ref}"; then
            echo "✔ Backed up ${ref} to local branch : ${BRANCH_BACKUP}"
          else
            echo "[ ERROR ] Failed to back up ${ref}"
            setExit
          fi
        done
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
  fi

  echo "⚠️  This cleans local artifacts (scripts/_project.sh), replaces the history of '${BRANCH_DEFAULT}'"
  echo "   with a single commit of the whole work tree, force-pushes it to origin,"
  echo "   and deletes the '${BRANCH_NAME}' branch (local and origin)."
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

  # >>>> Directory
  # After the confirmation : the cleanup result is part of the reset commit (git add -A in setUtility).
  if [ -f "${PROJECT_PATH}/scripts/_project.sh" ]; then
    source "${PROJECT_PATH}/scripts/_project.sh"
  else
    echo "Please check a file : ./scripts/_project.sh" && setExit
  fi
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

  # BRANCH_DEFAULT · BRANCH_NAME · BRANCH_TEMP · COMMIT_MESSAGE · BRANCH_DEFAULT_REMOTE_SHA come from setProject.

  # 1. Create an orphan branch
  if ! git checkout --orphan "${BRANCH_TEMP}"; then
    echo "[ ERROR ] Failed to create orphan branch : ${BRANCH_TEMP}"
    setExit
  fi
  echo "✔ Created orphan branch: ${BRANCH_TEMP}"
  echo

  # 2. Stage every file and commit — stop here on failure, while '${BRANCH_DEFAULT}' is still intact
  if ! git add -A || ! git commit -m "${COMMIT_MESSAGE}"; then
    echo "[ ERROR ] Commit failed. '${BRANCH_DEFAULT}' was not touched. Return with : git checkout ${BRANCH_DEFAULT}"
    setExit
  fi
  echo "✔ Committed all files with message: ${COMMIT_MESSAGE}"
  echo

  # 3. Delete the old default branch
  if ! git branch -D "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Failed to delete branch : ${BRANCH_DEFAULT}"
    setExit
  fi
  echo "✔ Deleted old ${BRANCH_DEFAULT} branch"
  echo

  # 4. Rename the orphan branch to the default branch
  if ! git branch -m "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Failed to rename ${BRANCH_TEMP} to ${BRANCH_DEFAULT}"
    setExit
  fi
  echo "✔ Renamed ${BRANCH_TEMP} to ${BRANCH_DEFAULT}"
  echo

  # 5. Push — the lease refuses the push if origin moved since setProject fetched it
  echo ">>>> Pushing to remote origin ${BRANCH_DEFAULT}..."
  if ! git push -u --force-with-lease="${BRANCH_DEFAULT}:${BRANCH_DEFAULT_REMOTE_SHA}" origin "${BRANCH_DEFAULT}"; then
    echo "[ ERROR ] Push rejected. The old history is still on 'origin/${BRANCH_DEFAULT}'."
    echo "          Restore the local branch with : git reset --hard origin/${BRANCH_DEFAULT}"
    setExit
  fi
  echo

  # 6. Delete develop — it no longer shares history with the default branch (merged or backed up in setProject)
  if git show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
    if ! git branch -D "${BRANCH_NAME}"; then
      echo "[ ERROR ] Failed to delete local branch : ${BRANCH_NAME}"
      setExit
    fi
    echo "✔ Deleted local ${BRANCH_NAME} branch"
  fi

  if git rev-parse --verify --quiet "origin/${BRANCH_NAME}" >/dev/null; then
    if ! git push origin --delete "${BRANCH_NAME}"; then
      echo "[ ERROR ] Failed to delete remote branch : origin/${BRANCH_NAME}"
      setExit
    fi
    echo "✔ Deleted origin/${BRANCH_NAME} branch"
  fi
  echo

  echo "ℹ️ The next run of ./scripts/utility/git/branch/develop/start.sh creates a fresh '${BRANCH_NAME}'."
  echo

  # 7. Show logs
  echo ">>>> Git Log (Latest 5)"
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
