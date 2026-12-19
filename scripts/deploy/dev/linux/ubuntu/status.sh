#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Linux - Ubuntu - Status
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

if [ "${PLATFORM_TYPE}" != "Linux" ]; then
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

  # >>>> Release
  if [ -f /etc/lsb-release ]; then
    echo ">>>> Release"
    echo

    cat /etc/lsb-release
    echo

    echo ">>>> Services"
    echo

    service --status-all | grep '\[ + \]'
    echo

    # >>>> TimeZone
    echo ">>>> TimeZone"
    timedatectl
    echo
  fi

  # >>>> Accounts (read-only)
  # deploy.sh opens a temporary NOPASSWD:ALL window (setPlatform -> setTools) and removes only the copy it created; the
  # dev deploy.sh in ~/.claude opens its own. sudoers rules apply to every process of the user - Claude Code sessions
  # started in this checkout included. docker is added by setDocker (scripts/utility/docker/_install.sh).
  # @see ./security/ABSTRACT.md - Sudo · Claude account
  echo -e ">>>> Accounts\n"

  if [ -e "/etc/sudoers.d/${USER}" ]; then
    echo "Temp sudoers  : [ WARN ] /etc/sudoers.d/${USER} exists - deploy.sh removes only the copy it created; outside a deploy, inspect it and remove it by hand"
  else
    echo "Temp sudoers  : none"
  fi

  local ACCOUNT_GROUPS ACCOUNT_GROUP ROOT_EQUIVALENT_GROUPS=""
  ACCOUNT_GROUPS="$(id -nG)"
  for ACCOUNT_GROUP in ${ACCOUNT_GROUPS}; do
    case "${ACCOUNT_GROUP}" in
      docker|lxd) ROOT_EQUIVALENT_GROUPS="${ROOT_EQUIVALENT_GROUPS} ${ACCOUNT_GROUP}" ;;
    esac
  done
  echo "Groups        : ${ACCOUNT_GROUPS}"
  if [ -n "${ROOT_EQUIVALENT_GROUPS}" ]; then
    echo "                root-equivalent:${ROOT_EQUIVALENT_GROUPS} - passwordless root stays available without any sudoers file"
  fi

  # Session data under the config directory is written 644, so the directories above it decide who can read it:
  # other accounts get in only when both the home directory and the config directory grant search (o+x).
  local CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}"
  local HOME_MODE_OCTAL CLAUDE_DIR_MODE_OCTAL
  HOME_MODE_OCTAL="$(stat -c '%a' "${HOME}" 2>/dev/null || echo 0)"
  CLAUDE_DIR_MODE_OCTAL="$(stat -c '%a' "${CLAUDE_DIR}" 2>/dev/null || echo 0)"
  if (( (8#${HOME_MODE_OCTAL} & 8#001) && (8#${CLAUDE_DIR_MODE_OCTAL} & 8#001) )); then
    echo "Claude data   : [ WARN ] home ${HOME_MODE_OCTAL} · ${CLAUDE_DIR} ${CLAUDE_DIR_MODE_OCTAL} - other accounts can read session data; chmod 700 ${CLAUDE_DIR}"
  else
    echo "Claude data   : home ${HOME_MODE_OCTAL} · ${CLAUDE_DIR} ${CLAUDE_DIR_MODE_OCTAL} - not reachable by other accounts"
  fi

  local CLAUDE_SECRET_FILE CLAUDE_SECRET_MODE
  for CLAUDE_SECRET_FILE in "${CLAUDE_DIR}/.credentials.json" "${HOME}/.claude.json"; do
    if [ ! -e "${CLAUDE_SECRET_FILE}" ]; then
      echo "Claude file   : ${CLAUDE_SECRET_FILE} absent"
      continue
    fi
    CLAUDE_SECRET_MODE="$(stat -c '%a' "${CLAUDE_SECRET_FILE}")"
    if [ "${CLAUDE_SECRET_MODE}" == "600" ]; then
      echo "Claude file   : ${CLAUDE_SECRET_FILE} 600"
    else
      echo "Claude file   : [ WARN ] ${CLAUDE_SECRET_FILE} is ${CLAUDE_SECRET_MODE} - chmod 600 ${CLAUDE_SECRET_FILE}"
    fi
  done

  # Only the two Remote Control keys are printed - another managed file may carry env values that must not reach a
  # terminal. ~/.claude installs the policy; a managed file sets precedence, it is not a boundary against this user.
  local CLAUDE_POLICY_FILE CLAUDE_POLICY_FOUND="no"
  for CLAUDE_POLICY_FILE in /etc/claude-code/managed-settings.json /etc/claude-code/managed-settings.d/*.json; do
    [ -f "${CLAUDE_POLICY_FILE}" ] || continue
    CLAUDE_POLICY_FOUND="yes"
    echo "Claude policy : ${CLAUDE_POLICY_FILE} $(grep -oE '"(disableRemoteControl|remoteControlAtStartup)"[[:space:]]*:[[:space:]]*(true|false)' "${CLAUDE_POLICY_FILE}" 2>/dev/null | tr -d ' ' | tr '\n' ' ')"
  done
  if [ "${CLAUDE_POLICY_FOUND}" == "no" ]; then
    echo "Claude policy : none in /etc/claude-code - Remote Control follows user settings"
  fi
  echo
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  echo ">>>> Git - Global"
  echo

  git config --global --list
  echo

  echo ">>>> Git - Local"
  echo

  git config --local --list
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Bundle
# ----------------------------------------------------------------------------------------------------------------------

# >>>> App

setPhp() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - App - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> PHP
  echo -e ">>>> PHP\n"

  php -v
  echo

  composer --version
  echo

  # >>>> Directory
  if [ -d app ]; then
    (
      cd app || return
      # >>>> PHP - Symfony Command
      if [ -f bin/console ]; then

        # >>>> App - PHP - Symfony Framework
        echo -e ">>>> App - PHP - Symfony Framework\n"

        # --------------------------------------------------------------------------------------------------------------
        # Symfony Framework - Requirements:
        # --------------------------------------------------------------------------------------------------------------
        if [ -f composer.lock ]; then
          symfony check:require
        fi
        echo

        # --------------------------------------------------------------------------------------------------------------
        # Symfony Framework - Security Vulnerabilities
        # --------------------------------------------------------------------------------------------------------------
        if [ -f composer.lock ]; then
          symfony check:security
        fi
        echo

        # --------------------------------------------------------------------------------------------------------------
        # Symfony Framework - Variable Export
        # --------------------------------------------------------------------------------------------------------------
        # >>>> Variable Export
        symfony var:export --multiline
        echo

      fi
    )
  else
    echo "[ ERROR ] There is not a folder : app"
    setExit
  fi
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

# >>>> Message

setRabbitMQ() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Message - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
}

# >>>> Server

setNginx() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Server - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo

  # >>>> Nginx
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local NGINX_STATUS
    NGINX_STATUS=$(systemctl is-active nginx)
    if [ "${NGINX_STATUS}" == "inactive" ]; then
      sudo systemctl start nginx
      sudo systemctl status nginx --no-pager
      echo
    fi
    echo -e "NGINX      : ${NGINX_STATUS}\n"

    sudo nginx -v

  else

    symfony server:status
    echo

    symfony server:ls
    echo

  fi
  echo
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

    local HOSTIP

    # >>>> Hosts
    echo -e ">>>> Hosts\n"
    sudo grep -v '#' /etc/hosts
    echo

    # >>>> Hardware
    echo -e ">>>> CPU\n"
    top -b -n 1 | head -n 5
    echo

    echo -e ">>>> Memory\n"
    free -m
    echo

    grep -i anon /proc/meminfo
    echo

    echo -e ">>>> SSD\n"
    df -h
    echo

    echo -e ">>>> Network\n"

    nmcli device status
    echo

    netstat -i
    echo

    netstat -rn
    echo

    # tcp6 rows stay: a "[::]:PORT" socket also takes IPv4 (net.ipv6.bindv6only=0), and the grep -v tcp6 this replaced
    # hid the two listeners open beyond loopback (*:7080 Symfony proxy, *:3389 RDP) until 2026-12-18.
    ss -Hltnp 2>/dev/null
    echo

    # >>>> Listeners beyond loopback (read-only)
    # A socket on 0.0.0.0, [::] or * takes connections from every network the host joins. With net.ipv6.bindv6only=0 a [::]
    # socket takes IPv4 too, so tcp6 rows count. *:7080 (Symfony CLI proxy) relays HTTP and CONNECT to every loopback
    # service - Redis answered +PONG through it in a 2026-12-18 test - so 127.0.0.1 binds are no boundary while it runs.
    # @see ./network/ABSTRACT.md - Port exposure
    echo -e ">>>> Listeners - beyond loopback\n"
    local listenAddr listenList
    listenList=$(ss -Hltn 2>/dev/null | awk '{print $4}' | grep -vE '^(127\.|\[::1\]:|\[::ffff:127\.)' | sort -u)
    if [ -z "${listenList}" ]; then
      echo "TCP           : none beyond loopback"
    fi
    while IFS= read -r listenAddr; do
      [ -n "${listenAddr}" ] || continue
      case "${listenAddr##*:}" in
        7080) echo "TCP           : [ WARN ] ${listenAddr} Symfony proxy - relays to every loopback service; keep it firewalled or run: symfony proxy:stop" ;;
        3389 | 3390) echo "TCP           : ${listenAddr} RDP - ufw admits allowed tailnet devices only" ;;
        22) echo "TCP           : ${listenAddr} SSH" ;;
        80 | 443) echo "TCP           : ${listenAddr} HTTP(S) - public on a prod server, unexpected on a dev host" ;;
        *) echo "TCP           : [ WARN ] ${listenAddr} - find the owner (ss -ltnp) and confirm the firewall does not admit it" ;;
      esac
    done <<< "${listenList}"
    echo "Firewall      : ufw $(systemctl is-active ufw 2>/dev/null) · $(grep -E '^ENABLED=' /etc/ufw/ufw.conf 2>/dev/null || echo 'ENABLED=?') - live rules need: sudo ufw status verbose"
    echo

    netstat -napo | grep -i time_wait
    echo

    echo -e ">>>> Firewall\n"
    sudo ufw status verbose --no-pager
    echo

    echo -e ">>>> Process\n"

    # >>>> Rsyslog
    local RSYSLOG_STATUS
    RSYSLOG_STATUS=$(systemctl is-active rsyslog)
    if [ "${RSYSLOG_STATUS}" == "inactive" ]; then
      sudo systemctl start rsyslog
      systemctl status rsyslog --no-pager
      echo
    fi
    echo -e "Rsyslog    : ${RSYSLOG_STATUS}\n"

    # >>>> Cron
    local CRON_STATUS
    CRON_STATUS=$(systemctl is-active cron)
    if [ "${CRON_STATUS}" == "inactive" ]; then
      sudo systemctl start cron
      sudo systemctl status cron --no-pager
      echo
    fi
    echo -e "Cron       : ${CRON_STATUS}\n"

    # >>>> Host
    hostnamectl
    echo

    uname -n
    echo

    arp
    echo

    # >>>> Hardware
    nmcli general status
    echo

    ip route show
    echo

    ip addr show
    echo

    grep -v '#' /etc/resolv.conf
    echo

    resolvectl status --no-pager
    echo

    # >>>> UFW
    sudo ufw status verbose --no-pager
    echo

    sudo journalctl -u ufw
    echo

    sudo journalctl -k | grep "UFW"
    echo

    sudo grep "BLOCK" /var/log/ufw.log
    echo

    # >>>> ebtables
    sudo dmesg | grep "EBT-"
    echo

    sudo grep "EBT-" /var/log/syslog
    echo

    sudo journalctl -k | grep "EBT-"
    echo

    #sudo tail -f /var/log/kern.log | grep "EBT-"

    # >>>> status
    netstat -r
    echo

    netstat -an | grep LISTEN
    echo

    #netstat -p
    #echo

    netstat -i
    echo

    netstat -s
    echo

    sudo ss -tulpn
    echo

    # ------------------------------------------------------------------------------------------------------------------
    # Security - Logs
    # ------------------------------------------------------------------------------------------------------------------
    YESTERDAY=$(date -d "yesterday" '+%Y-%m-%d 12:00:00')
    TODAY=$(date '+%Y-%m-%d 00:00:00')
    ONE_HOUR_AGO=$(date -d "1 hour ago" '+%Y-%m-%d %H:%M:%S')

    journalctl -p err --since="${ONE_HOUR_AGO}" --no-pager
    echo

    journalctl -u NetworkManager --since="${ONE_HOUR_AGO}" --no-pager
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
setPhp

# >>>> Cache
#setRedis

# >>>> Database
#setPostgreSQL

# >>>> Message
#setRabbitMQ

# >>>> Server
setNginx

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------
#setBuild

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------
setDocker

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
