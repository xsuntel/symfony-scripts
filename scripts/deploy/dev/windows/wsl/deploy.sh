#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Windows - WSL - Deploy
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

# >>>> WSL2 kernel is tagged "-microsoft-standard-WSL2" — block native Ubuntu machines
if ! grep -qi "microsoft" /proc/sys/kernel/osrelease; then
  echo
  echo "Please check WSL2 Environment"
  setExit
fi

# >>>> Environment

# >>>> The systemctl calls below require systemd as PID 1 — WSL2 needs systemd=true in /etc/wsl.conf
if [ ! -d /run/systemd/system ]; then
  echo
  echo "Please enable systemd : set 'systemd=true' under [boot] in /etc/wsl.conf, then run 'wsl --shutdown'"
  setExit
fi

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

# Removes the temporary NOPASSWD sudoers only when this run created it (a pre-existing file is left alone).
# Runs at the end of setTools and from the EXIT/INT/TERM traps; setExit (_abstract.sh) calls it before its SIGKILL.
removeTempSudoers() {
  if [ "${DEPLOY_TEMP_SUDOERS:-}" == "true" ]; then
    sudo rm -f "/etc/sudoers.d/${USER:?}"
    unset DEPLOY_TEMP_SUDOERS
    trap - EXIT INT TERM
  fi
}

setPlatform() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Platform"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

    # >>>> User - Permission
    # Temporary for this deploy only - the window runs from here to the end of setTools, so setProject, setPhp,
    # setBuild and setDocker (composer/npm scripts, image builds) also run with passwordless root. sudoers rules apply
    # to every process of ${USER}, Claude Code sessions included - security/ABSTRACT.md "Sudo".
    if [ ! -f "/etc/sudoers.d/${USER:?}" ]; then
      # A broken sudoers.d file locks out sudo entirely, including the `sudo rm` that would repair it -
      # so validate a staging copy first and only then install it with its final owner and mode.
      local sudoersStage
      sudoersStage=$(mktemp)
      echo "${USER} ALL=(ALL) NOPASSWD:ALL" > "${sudoersStage}"
      if ! visudo -cf "${sudoersStage}" > /dev/null; then
        rm -f "${sudoersStage}"
        echo "Please check a file : /etc/sudoers.d/${USER}" && setExit
      fi
      trap removeTempSudoers EXIT
      trap 'removeTempSudoers; exit 130' INT TERM
      DEPLOY_TEMP_SUDOERS="true"
      sudo install -m 0440 -o root -g root "${sudoersStage}" "/etc/sudoers.d/${USER}"
      rm -f "${sudoersStage}"
      echo
    fi

    # >>>> WSL2 kernel is managed by Windows (wsl --update) — no dpkg kernel packages, no GRUB
    echo -e ">>>> Linux - kernel : $(uname -r)\n"

    sudo systemctl daemon-reload
    echo
  fi

  # >>>> Linux - Base

  if [ -f "${PROJECT_PATH}/scripts/_platform.sh" ]; then
    source "${PROJECT_PATH}/scripts/_platform.sh"
  else
    echo "Please check a file : ./scripts/_platform.sh"; exit 1
  fi

  # >>>> Linux - Environment

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/environment/_crontab.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/environment/_crontab.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/environment/_crontab.sh"; exit 1
  fi
  echo

  # >>>> Linux - Network

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/network/_base.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/network/_base.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/network/_base.sh"; exit 1
  fi
  echo

  # >>>> Linux - Packages

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_base.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_base.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/packages/_base.sh"; exit 1
  fi
  echo

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_network.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_network.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/packages/_network.sh"; exit 1
  fi
  echo

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_ubuntu_pro.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/packages/_ubuntu_pro.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/packages/_ubuntu_pro.sh"; exit 1
  fi
  echo

  # >>>> Linux - Security

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_directories.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_directories.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/security/_directories.sh"; exit 1
  fi
  echo

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_files.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_files.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/security/_files.sh"; exit 1
  fi
  echo

  if [ -f "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_users.sh" ]; then
    source "${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/security/_users.sh"
  else
    echo "Please check a file : ./scripts/deploy/dev/windows/wsl/security/_users.sh"; exit 1
  fi
  echo

  # >>>> Linux - Utility

  sudo apt-get autoremove -y && sudo apt-get autoclean -y
  echo
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Git
  if [ -f "${PROJECT_PATH}/scripts/utility/git/_config.sh" ]; then
    source "${PROJECT_PATH}/scripts/utility/git/_config.sh"
  else
    echo "Please check a file : ./scripts/utility/git/_config.sh"; exit 1
  fi

  # >>>> Directory
  if [ -f "${PROJECT_PATH}/scripts/_project.sh" ]; then
    source "${PROJECT_PATH}/scripts/_project.sh"
  else
    echo "Please check a file : ./scripts/_project.sh"; exit 1
  fi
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
  if [ -f "${PROJECT_PATH}"/scripts/bundle/app/php/_install.sh ]; then
    source "${PROJECT_PATH}"/scripts/bundle/app/php/_install.sh
  else
    echo "Please check a file : ./scripts/bundle/app/php/_install.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Command Line Interface
  if [ -f "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_command.sh ]; then
    source "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_command.sh
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_command.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Components
  if [ -f "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_components.sh ]; then
    source "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_components.sh
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_components.sh"; exit 1
  fi
  echo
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
}

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------

setBuild() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Build - App"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> PHP - Symfony Framework - Deployment
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_deployment.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_deployment.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_deployment.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Permissions - (Optional)


  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Database    - (Optional)


  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Cron jobs   - (Optional)


  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Messenger   - (Optional)


  # >>>> PHP - Symfony Framework - Deployment - Front-End - AssetMapper - (Optional)
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_assetmapper.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_assetmapper.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/assets/_assetmapper.sh"; exit 1
  fi
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------

setDocker() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Docker - Containers"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Docker
  if [ -f "${PROJECT_PATH}"/scripts/utility/docker/_install.sh ]; then
    source "${PROJECT_PATH}"/scripts/utility/docker/_install.sh
  else
    echo "Please check a file : ./scripts/utility/docker/_install.sh"; exit 1
  fi
  echo

  # >>>> Docker - Containers
  if [ -f "${PROJECT_PATH}"/scripts/utility/docker/_deploy.sh ]; then
    source "${PROJECT_PATH}"/scripts/utility/docker/_deploy.sh
  else
    echo "Please check a file : ./scripts/utility/docker/_deploy.sh"; exit 1
  fi
  echo

  echo -e ">>>> Docker - System Disk Usage\n"

  docker system df
  echo

  echo -e ">>>> Docker - Running Containers\n"

  docker ps
  echo

  sudo lsof -i | grep docker-pr
  echo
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

    hostnamectl
    echo

    echo ">>>> ${PLATFORM_TYPE} - Process"
    echo

    # >>>> Cron
    local CRON_STATUS
    CRON_STATUS=$(systemctl is-active cron)
    if [ "${CRON_STATUS}" == "inactive" ]; then
      sudo systemctl start cron
      sudo systemctl status cron --no-pager
      echo
    fi
    echo -e "Cron       : ${CRON_STATUS}\n"

    # >>>> Rsyslog
    local RSYSLOG_STATUS
    RSYSLOG_STATUS=$(systemctl is-active rsyslog)
    if [ "${RSYSLOG_STATUS}" == "inactive" ]; then
      sudo systemctl start rsyslog
      sudo systemctl status rsyslog --no-pager
      echo
    fi
    echo "Rsyslog    : ${RSYSLOG_STATUS}"
    echo

    # >>>> User
    echo ">>>> ${PLATFORM_TYPE} - Users"
    echo

    # End of the temporary NOPASSWD window opened in setPlatform - removes only the copy this run created.
    removeTempSudoers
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

  # >>>> PHP - Symfony Framework - Server
  if [ -f "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_server.sh ]; then
    source "${PROJECT_PATH}"/scripts/bundle/app/symfony/config/_server.sh
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_server.sh"; exit 1
  fi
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
#setNginx

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------
setBuild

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
setUtility

# ----------------------------------------------------------------------------------------------------------------------
# END
# ----------------------------------------------------------------------------------------------------------------------

setEnd
