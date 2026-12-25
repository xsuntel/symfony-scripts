#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Mac - MacOS - Status
# ----------------------------------------------------------------------------------------------------------------------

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

if [ "${PLATFORM_TYPE}" != "Darwin" ]; then
  echo
  echo "Please check Operating System"
  setExit
fi

# >>>> Environment

setEnvironment() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ENV ] ${PLATFORM_TYPE} - ${PLATFORM_PROCESSOR}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  # >>>> Select one of some environments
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
}

# >>>> Platform

setPlatform() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Platform "
  echo "---------------------------------------------------------------------------------------------------------------"
  echo

  # >>>> Accounts (read-only)
  # This repository does not deploy the Claude Code managed policy on macOS (neither does ~/.claude) - see
  # ./security/ABSTRACT.md Claude account. /usr/bin/stat is spelled out so a Homebrew GNU stat on PATH cannot change the format.
  echo -e ">>>> Accounts\n"

  local ACCOUNT_GROUPS
  ACCOUNT_GROUPS="$(id -Gn)"
  echo "Groups        : ${ACCOUNT_GROUPS}"
  case " ${ACCOUNT_GROUPS} " in
    *" admin "*) echo "                admin - sudo is open with this account's password" ;;
  esac

  # Session data under the config directory is written 644, so the directories above it decide who can read it:
  # other accounts get in only when both the home directory and the config directory grant search (o+x).
  local CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}"
  local HOME_MODE_OCTAL CLAUDE_DIR_MODE_OCTAL
  HOME_MODE_OCTAL="$(/usr/bin/stat -f '%Lp' "${HOME}" 2>/dev/null || echo 0)"
  CLAUDE_DIR_MODE_OCTAL="$(/usr/bin/stat -f '%Lp' "${CLAUDE_DIR}" 2>/dev/null || echo 0)"
  if (( (8#${HOME_MODE_OCTAL} & 8#001) && (8#${CLAUDE_DIR_MODE_OCTAL} & 8#001) )); then
    echo "Claude data   : [ WARN ] home ${HOME_MODE_OCTAL} · ${CLAUDE_DIR} ${CLAUDE_DIR_MODE_OCTAL} - other accounts can read session data; chmod 700 ${CLAUDE_DIR}"
  else
    echo "Claude data   : home ${HOME_MODE_OCTAL} · ${CLAUDE_DIR} ${CLAUDE_DIR_MODE_OCTAL} - not reachable by other accounts"
  fi

  local CLAUDE_SECRET_FILE CLAUDE_SECRET_MODE
  for CLAUDE_SECRET_FILE in "${CLAUDE_DIR}/.credentials.json" "${HOME}/.claude.json"; do
    if [ ! -e "${CLAUDE_SECRET_FILE}" ]; then
      case "${CLAUDE_SECRET_FILE}" in
        */.credentials.json) echo "Claude file   : ${CLAUDE_SECRET_FILE} absent - the login is in the Keychain" ;;
        *)                   echo "Claude file   : ${CLAUDE_SECRET_FILE} absent" ;;
      esac
      continue
    fi
    CLAUDE_SECRET_MODE="$(/usr/bin/stat -f '%Lp' "${CLAUDE_SECRET_FILE}")"
    if [ "${CLAUDE_SECRET_MODE}" == "600" ]; then
      echo "Claude file   : ${CLAUDE_SECRET_FILE} 600"
    else
      echo "Claude file   : [ WARN ] ${CLAUDE_SECRET_FILE} is ${CLAUDE_SECRET_MODE} - chmod 600 ${CLAUDE_SECRET_FILE}"
    fi
  done

  # Only the two Remote Control keys are printed - another managed file may carry env values that must not reach a terminal.
  local CLAUDE_POLICY_DIR="/Library/Application Support/ClaudeCode"
  local CLAUDE_POLICY_FILE CLAUDE_POLICY_FOUND="no"
  for CLAUDE_POLICY_FILE in "${CLAUDE_POLICY_DIR}/managed-settings.json" "${CLAUDE_POLICY_DIR}"/managed-settings.d/*.json; do
    [ -f "${CLAUDE_POLICY_FILE}" ] || continue
    CLAUDE_POLICY_FOUND="yes"
    echo "Claude policy : ${CLAUDE_POLICY_FILE} $(grep -oE '"(disableRemoteControl|remoteControlAtStartup)"[[:space:]]*:[[:space:]]*(true|false)' "${CLAUDE_POLICY_FILE}" 2>/dev/null | tr -d ' ' | tr '\n' ' ')"
  done
  if [ "${CLAUDE_POLICY_FOUND}" == "no" ]; then
    echo "Claude policy : none in ${CLAUDE_POLICY_DIR} - Remote Control follows user settings (not deployed on macOS)"
  fi
  echo
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# ----------------------------------------------------------------------------------------------------------------------
# Bundle
# ----------------------------------------------------------------------------------------------------------------------

# >>>> App

setPhp() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - App - Packages"
  echo "---------------------------------------------------------------------------------------------------------------"
}

# >>>> Cache

setRedis() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Cache - Packages"
  echo -e  "---------------------------------------------------------------------------------------------------------\n"
}

# >>>> Database

setPostgreSQL() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Database - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Server

setNginx() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Server - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------

setBuild() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Build - App"
  echo "---------------------------------------------------------------------------------------------------------------"
}

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------

setDocker() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Docker - Containers"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

    # >>>> Docker Desktop                                                               https://docs.docker.com/reference/
    echo -e ">>>> Docker Version\n"
    docker version
    echo

    echo -e ">>>> Docker Info\n"
    docker info
    echo

    # >>>> Docker - System
    echo -e ">>>> Docker - System\n"
    docker system df
    echo

    # >>>> Docker - Images
    echo -e ">>>> Docker - images\n"
    docker image ls
    echo

    # >>>> Docker - Container
    echo -e ">>>> Docker - Container\n"
    docker container ls
    echo

  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Provider ( Cloud Service Providers )
# ----------------------------------------------------------------------------------------------------------------------

setProvider() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Provider ( Cloud Service Providers )"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# ----------------------------------------------------------------------------------------------------------------------
# Tools for VM ( Instance )
# ----------------------------------------------------------------------------------------------------------------------

setTools() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Tools for VM ( Instance )"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

    # >>>> Host
    scutil --get ComputerName
    echo

    hostname
    echo

    uname -n
    echo

    arp -a
    echo

    # >>>> Hardware
    networksetup -listallhardwareports
    echo

    route -n get default
    echo

    netstat -rn
    echo

    ifconfig
    echo

    grep -v '#' /etc/resolv.conf
    echo

    scutil --dns
    echo

    # >>>> Firewall
    # Read-only query, so no sudo (avoids a password prompt)
    /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
    echo

    # pfctl is root-only; sudo -n uses a cached credential or skips instead of prompting for a password.
    sudo -n pfctl -s info 2>/dev/null || echo "[ SKIP ] pfctl requires root - run: sudo pfctl -s info"
    echo

    # >>>> status
    netstat -r
    echo

    netstat -an | grep LISTEN
    echo

    # >>>> Listeners beyond loopback (read-only)
    # The Application Firewall is the only inbound filter on macOS (no pf rules are deployed) and Apple's guide does not
    # state its default. *:7080 (Symfony CLI proxy) relays HTTP and CONNECT to every loopback service (Linux test 2026-12-18).
    # @see ./network/ABSTRACT.md - Port exposure
    echo -e ">>>> Listeners - beyond loopback\n"
    local listenAddr listenList
    listenList=$(netstat -an -p tcp 2>/dev/null | awk '$6 == "LISTEN" {print $4}' | grep -vE '^(127\.|::1\.|fe80::1%lo0\.)' | sort -u)
    if [ -z "${listenList}" ]; then
      echo "TCP           : none beyond loopback"
    fi
    while IFS= read -r listenAddr; do
      [ -n "${listenAddr}" ] || continue
      case "${listenAddr##*.}" in
        7080) echo "TCP           : [ WARN ] ${listenAddr} Symfony proxy - relays to every loopback service; keep the firewall on or run: symfony proxy:stop" ;;
        22) echo "TCP           : ${listenAddr} SSH (Remote Login)" ;;
        *) echo "TCP           : [ WARN ] ${listenAddr} - find the owner (lsof -nP -iTCP -sTCP:LISTEN) and whether the firewall admits it" ;;
      esac
    done <<< "${listenList}"
    echo "Firewall      : $(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null || echo 'unreadable')"
    echo

    #netstat -p
    #echo

    netstat -i
    echo

    netstat -s
    echo

    # No sudo (avoids a password prompt) - lists only the current user's listening processes.
    lsof -iTCP -sTCP:LISTEN -n -P
    echo

    # ------------------------------------------------------------------------------------------------------------------
    # Security - Logs
    # ------------------------------------------------------------------------------------------------------------------
    log show --predicate 'messageType == error' --last 1h --style compact
    echo

    fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------

setUtility() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Utility"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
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
# Bundle
# ----------------------------------------------------------------------------------------------------------------------

# >>>> App
#setPhp

# >>>> Cache
#setRedis

# >>>> Database
#setPostgreSQL

# >>>> Server
#setNginx

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------
#setBuild

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------
#setDocker

# ----------------------------------------------------------------------------------------------------------------------
# Provider ( Cloud Service Providers )
# ----------------------------------------------------------------------------------------------------------------------
#setProvider

# ----------------------------------------------------------------------------------------------------------------------
# Tools for VM ( Instance )
# ----------------------------------------------------------------------------------------------------------------------
setTools

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------
#setUtility

# ----------------------------------------------------------------------------------------------------------------------
# END
# ----------------------------------------------------------------------------------------------------------------------

setEnd
