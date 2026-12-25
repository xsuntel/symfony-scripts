#!/bin/bash

#set -euo pipefail
# Phases are toggled by commenting out their call below; without this every disabled phase reports SC2329.
# shellcheck disable=SC2329
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Prod - Hostinger - VPS - Deploy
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
  select num in "prod" "exit"; do
    case "${REPLY}" in
    1)
      # >>>> Prod Environment
      ENVIRONMENT_NAME="prod"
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

  # select ends without taking any branch on stdin EOF (non-TTY run), leaving ENVIRONMENT_NAME empty
  if [ -z "${ENVIRONMENT_NAME}" ]; then
    echo "[ ERROR ] No environment selected"
    setExit
  fi
  echo
}

# >>>> Platform

setPlatform() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Platform"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Linux - Base
  if [ -f "${PROJECT_PATH}/scripts/_platform.sh" ]; then
    source "${PROJECT_PATH}/scripts/_platform.sh"
  else
    echo "Please check a file : ./scripts/_platform.sh"; exit 1
  fi
  echo

  # >>>> Linux - Server
  if [ -f "${PROJECT_PATH}/scripts/bundle/server/supervisor/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/server/supervisor/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/server/supervisor/_install.sh"; exit 1
  fi
  echo
}

# >>>> Project

setProject() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Project : ${PROJECT_NAME}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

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
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/php/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/php/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/php/_install.sh"; exit 1
  fi
  echo

  # >>>> PHP - Remove some packages
  local delPackageList="php${PHP_VERSION}-cgi php${PHP_VERSION}-xdebug"
  for pkgItem in ${delPackageList}; do
      local APT_PKG_INFO
      # remove, not purge: keeps the package conffiles on the prod host
      APT_PKG_INFO=$(apt_package_status "${pkgItem}")
      if [ "${APT_PKG_INFO}" == "installed" ]; then
          sudo apt remove -y "${pkgItem}"
          echo
      fi
  done

  # >>>> PHP-FPM - conf.d/20-xdebug.ini
  if [ -f "/etc/php/${PHP_VERSION}/fpm/conf.d/20-xdebug.ini" ]; then
      sudo rm -fv "/etc/php/${PHP_VERSION}/fpm/conf.d/20-xdebug.ini"
  fi

  if [ -f /var/log/xdebug.log ]; then
      sudo rm -fv /var/log/xdebug.log
  fi

  # >>>> PHP - Symfony Framework - Command Line Interface
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_command.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_command.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_command.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Components
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_components.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_components.sh"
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
  echo

  # >>>> Redis
  if [ -f "${PROJECT_PATH}/scripts/bundle/cache/redis/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/cache/redis/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/cache/redis/_install.sh"; exit 1
  fi
  echo
}

# >>>> Database

setPostgreSQL() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Database - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo

  # >>>> PostgreSQL
  if [ -f "${PROJECT_PATH}/scripts/bundle/database/postgresql/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/database/postgresql/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/database/postgresql/_install.sh"; exit 1
  fi
  echo
}

# >>>> Message

setRabbitMQ() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Message - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo

  # >>>> RabbitMQ
  if [ -f "${PROJECT_PATH}/scripts/bundle/message/rabbitmq/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/message/rabbitmq/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/message/rabbitmq/_install.sh"; exit 1
  fi
  echo
}

# >>>> Server

setNginx() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - Server - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo

  # >>>> Nginx
  if [ -f "${PROJECT_PATH}/scripts/bundle/server/nginx/_install.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/server/nginx/_install.sh"
  else
    echo "Please check a file : ./scripts/bundle/server/nginx/_install.sh"; exit 1
  fi
  echo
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
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_permissions.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_permissions.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_permissions.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Deployment - Back-End  - OPcache
  # Must stay after _deployment.sh and _permissions.sh: prod pins opcache.validate_timestamps=0,
  # so the FPM restart in setPhp() above predates the code swap and leaves stale bytecode live.
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_opcache.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_opcache.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_opcache.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Database    - (Optional)
  #if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_database.sh" ]; then
  #  source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_database.sh"
  #else
  #  echo "Please check a file : ./scripts/bundle/app/symfony/config/_database.sh"; exit 1
  #fi
  #echo

  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Cron jobs   - (Optional)
  #if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_cron.sh" ]; then
  #  source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_cron.sh"
  #else
  #  echo "Please check a file : ./scripts/bundle/app/symfony/config/_cron.sh"; exit 1
  #fi
  #echo

  # >>>> PHP - Symfony Framework - Deployment - Back-End  - Messenger   - (Optional)
  if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_messenger.sh" ]; then
    source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/_messenger.sh"
  else
    echo "Please check a file : ./scripts/bundle/app/symfony/config/_messenger.sh"; exit 1
  fi
  echo

  # >>>> PHP - Symfony Framework - Deployment - Front-End - AssetMapper - (Optional) OR Webpack Encore
  # Enable exactly one of the two - they are alternative asset pipelines, not a sequence.
  #if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_assetmapper.sh" ]; then
  #  source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_assetmapper.sh"
  #else
  #  echo "Please check a file : ./scripts/bundle/app/symfony/config/assets/_assetmapper.sh"; exit 1
  #fi
  #echo

  #if [ -f "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_webpack.sh" ]; then
  #  source "${PROJECT_PATH}/scripts/bundle/app/symfony/config/assets/_webpack.sh"
  #else
  #  echo "Please check a file : ./scripts/bundle/app/symfony/config/assets/_webpack.sh"; exit 1
  #fi
  #echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------

setDocker() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Docker - Containers"
  echo "---------------------------------------------------------------------------------------------------------------"
}

# ----------------------------------------------------------------------------------------------------------------------
# Provider ( Cloud Service Providers )
# ----------------------------------------------------------------------------------------------------------------------

setProvider() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Provider ( Cloud Service Providers )"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Tools for VM ( Instance )
# ----------------------------------------------------------------------------------------------------------------------

setTools() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Tools for VM ( Instance )"
  echo "---------------------------------------------------------------------------------------------------------------"


  echo ">>>> Platform - Process"
  echo

  # >>>> Firewall
  # ufw.service is a oneshot unit with RemainAfterExit=yes and ufw-init exits 0 when ENABLED=no, so
  # `systemctl is-active ufw` says "active" while the filter is off. Starting the unit only re-applies an
  # already enabled firewall. Report the filter state itself, and never enable it here: without an SSH
  # allow rule in both ufw and the hPanel firewall that cuts remote access.
  # @see scripts/deploy/prod/hostinger/vps/ABSTRACT.md (## Hostinger VPS)
  if [ "$(systemctl is-active ufw)" == "inactive" ]; then
    sudo systemctl start ufw
    sudo systemctl status ufw --no-pager
    echo
  fi
  local UFW_STATUS
  UFW_STATUS=$(sudo env LC_ALL=C ufw status | awk '/^Status:/ {print $2}')
  echo "Firewall   : ${UFW_STATUS:-unknown}"
  if [ "${UFW_STATUS}" != "active" ]; then
    echo "[ WARN ] ufw is not filtering - allow the SSH port in ufw and the hPanel firewall, then run: sudo ufw enable"
  fi
  echo

  # >>>> Cron
  local CRON_STATUS
  CRON_STATUS=$(systemctl is-active cron)
  if [ "${CRON_STATUS}" == "inactive" ]; then
    sudo systemctl start cron
    sudo systemctl status cron --no-pager
    echo
  fi
  echo "Cron       : ${CRON_STATUS}"
  echo

  # >>>> Supervisor
  local SUPERVISOR_STATUS
  SUPERVISOR_STATUS=$(systemctl is-active supervisor)
  if [ "${SUPERVISOR_STATUS}" == "inactive" ]; then
    sudo systemctl start supervisor
    sudo systemctl status supervisor --no-pager
    echo
  fi
  echo "Supervisor : ${SUPERVISOR_STATUS}"
  echo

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

  echo
  echo ">>>> Architecture"
  echo

  # >>>> App
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local PHP_STATUS
    PHP_STATUS=$(systemctl is-active "php${PHP_VERSION}-fpm")
    if [ "${PHP_STATUS}" == "inactive" ]; then
        sudo systemctl start "php${PHP_VERSION}-fpm"
        sudo systemctl status "php${PHP_VERSION}-fpm" --no-pager
        echo
    fi
    echo "PHP-FPM    : ${PHP_STATUS}"
    echo
  fi

  # >>>> Cache
  # Host services in prod (dev runs them as containers). The unit name matches
  # scripts/bundle/cache/redis/_install.sh, which enables redis-server.
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local REDIS_STATUS
    REDIS_STATUS=$(systemctl is-active redis-server)
    if [ "${REDIS_STATUS}" == "inactive" ]; then
      sudo systemctl start redis-server
      sudo systemctl status redis-server --no-pager
      echo
    fi
    echo "Cache      : ${REDIS_STATUS}"
    echo
  fi

  # >>>> Database
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local POSTGRESQL_STATUS
    POSTGRESQL_STATUS=$(systemctl is-active postgresql)
    if [ "${POSTGRESQL_STATUS}" == "inactive" ]; then
      sudo systemctl start postgresql
      sudo systemctl status postgresql --no-pager
      echo
    fi
    echo "Database   : ${POSTGRESQL_STATUS}"
    echo
  fi

  # >>>> Message
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local RABBITMQ_STATUS
    RABBITMQ_STATUS=$(systemctl is-active rabbitmq-server)
    if [ "${RABBITMQ_STATUS}" == "inactive" ]; then
      sudo systemctl start rabbitmq-server
      sudo systemctl status rabbitmq-server --no-pager
      echo
    fi
    echo "Message    : ${RABBITMQ_STATUS}"
    echo
  fi

  # >>>> Server
  if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
    local NGINX_STATUS
    NGINX_STATUS=$(systemctl is-active nginx)
    if [ "${NGINX_STATUS}" == "inactive" ]; then
      sudo systemctl start nginx
      sudo systemctl status nginx --no-pager
      echo
    fi
    echo -e "NGINX      : ${NGINX_STATUS}\n"
  fi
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
setRedis

# >>>> Database
setPostgreSQL

# >>>> Message
setRabbitMQ

# >>>> Server
setNginx

# ----------------------------------------------------------------------------------------------------------------------
# Build
# ----------------------------------------------------------------------------------------------------------------------
setBuild

# ----------------------------------------------------------------------------------------------------------------------
# Docker - Containers
# ----------------------------------------------------------------------------------------------------------------------
#setDocker

# ----------------------------------------------------------------------------------------------------------------------
# Provider ( Cloud Service Providers )
# ----------------------------------------------------------------------------------------------------------------------
setProvider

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
