#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Abstract
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Platform
PLATFORM_TYPE=$(uname -s)
PLATFORM_PROCESSOR=$(uname -m)

# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Helpers - Packages ( apt )
# ----------------------------------------------------------------------------------------------------------------------
# Ported 2026-12-13 from ~/.claude/scripts/_abstract.sh (SoT: ~/.claude/output-styles/utility-shell-script-style.md).
# They replace the `dpkg -l | grep -i "${pkg}" | awk … | cut … | awk "/^${pkg}$/"` chain, which counted a package left
# in "config-files" (rc) state as installed — so a removed package was never reinstalled — and could not match a
# mixed-case name. Linux (Debian/Ubuntu) only: every caller sits in a Linux branch.

# Echoes the dpkg status of a package: "installed", "config-files", "not-installed", or empty
# when the package is unknown to dpkg.
#
# $1 : exact package name (dpkg names are lowercase)
apt_package_status() {
  dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null
}

# Installs every package in the list that is not already installed.
# A package left in "config-files" state counts as absent - its binaries are gone.
#
# $1 : space-separated package names (intentionally unquoted on expansion to split on words)
apt_install_packages() {
  local PACKAGE_LIST="$1"
  local PACKAGE_NAME

  for PACKAGE_NAME in ${PACKAGE_LIST}; do
    if [ "$(apt_package_status "${PACKAGE_NAME}")" != "installed" ]; then
      sudo apt install -y "${PACKAGE_NAME}"
      echo
    fi
  done
}

# Purges every package in the list that dpkg still knows about.
# "config-files" is included on purpose - purge is what clears those leftovers.
#
# $1 : space-separated package names (intentionally unquoted on expansion to split on words)
apt_purge_packages() {
  local PACKAGE_LIST="$1"
  local PACKAGE_NAME
  local PACKAGE_STATUS

  for PACKAGE_NAME in ${PACKAGE_LIST}; do
    PACKAGE_STATUS=$(apt_package_status "${PACKAGE_NAME}")
    if [ "${PACKAGE_STATUS}" == "installed" ] || [ "${PACKAGE_STATUS}" == "config-files" ]; then
      sudo apt purge -y "${PACKAGE_NAME}"
      echo
    fi
  done
}

# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Helpers - Users
# ----------------------------------------------------------------------------------------------------------------------

# Deletes every local account in the list that currently exists.
#
# `id` resolves an exact account through NSS - the old `/etc/passwd | grep -i` scan matched substrings and, when two
# names collided (snmp / snmpd), returned two lines so that *neither* account was deleted.
#
# ⚠️ userdel is destructive - every name passed here must be one the caller intends to remove. Never pass service
#    accounts that a natively installed bundle runs as (redis, postgres, rabbitmq, epmd).
#
# Accounts declared in sysusers.d are skipped: systemd-sysusers recreates them on boot and on package updates, so
# deleting one is not durable and only breaks the owning package meanwhile. Removing such an account for real means
# purging the package that ships it - apt_purge_packages() is the tool for that.
#
# $1 : space-separated account names (intentionally unquoted on expansion to split on words)
userdel_accounts() {
  local ACCOUNT_LIST="$1"
  local ACCOUNT_NAME
  local SYSUSERS_DIR
  local SYSUSERS_DIRS=()
  local DECLARED

  # Only pass directories that exist: grep exits 2 on a missing path even when it matched elsewhere.
  for SYSUSERS_DIR in /usr/lib/sysusers.d /usr/local/lib/sysusers.d /etc/sysusers.d; do
    [ -d "${SYSUSERS_DIR}" ] && SYSUSERS_DIRS+=("${SYSUSERS_DIR}")
  done

  for ACCOUNT_NAME in ${ACCOUNT_LIST}; do
    if ! id -u "${ACCOUNT_NAME}" > /dev/null 2>&1; then
      continue
    fi

    # `u` and `u!` entries both declare a user; the name is the second field.
    DECLARED=""
    if [ ${#SYSUSERS_DIRS[@]} -gt 0 ]; then
      DECLARED="$(grep -rhE "^u!?[[:space:]]+${ACCOUNT_NAME}[[:space:]]" "${SYSUSERS_DIRS[@]}" 2>/dev/null || true)"
    fi

    if [ -n "${DECLARED}" ]; then
      echo "Skip  : ${ACCOUNT_NAME} (declared in sysusers.d - systemd-sysusers would recreate it)"
      continue
    fi

    sudo userdel "${ACCOUNT_NAME}"
  done
}

# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Start
# ----------------------------------------------------------------------------------------------------------------------

setStart() {
  echo
  echo "==============================================================================================================="
  echo ">>>>  START                                                                  $(date)"
  echo "==============================================================================================================="
  echo
}

# ----------------------------------------------------------------------------------------------------------------------
# Scripts - End
# ----------------------------------------------------------------------------------------------------------------------

setEnd() {

  # --------------------------------------------------------------------------------------------------------------------
  # Abstract
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Environment
  unset ENVIRONMENT_NAME

  # >>>> Platform
  unset PLATFORM_TIMEZONE

  # >>>> Project
  unset PROJECT_NAME
  unset PROJECT_PATH

  # --------------------------------------------------------------------------------------------------------------------
  # Bundle
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> App
  unset PHP_VERSION
  unset PHP_NETWORK_FRONTEND_IP_ADDRESS
  unset PHP_NETWORK_BACKEND_IP_ADDRESS
  unset SYMFONY_VERSION

  unset NODE_VERSION

  # >>>> Cache
  unset REDIS_VERSION
  unset REDIS_NETWORK_FRONTEND_IP_ADDRESS
  unset REDIS_NETWORK_BACKEND_IP_ADDRESS
  unset REDIS_NETWORK_PORT
  unset REDIS_HOST
  unset REDIS_PORT
  unset REDIS_ROOT_USER
  unset REDIS_ROOT_PASSWORD

  # >>>> Database
  unset MYSQL_VERSION
  unset MYSQL_NETWORK_FRONTEND_IP_ADDRESS
  unset MYSQL_NETWORK_BACKEND_IP_ADDRESS
  unset MYSQL_NETWORK_PORT
  unset MYSQL_HOST
  unset MYSQL_PORT
  unset MYSQL_DB
  unset MYSQL_USER
  unset MYSQL_PASSWORD

  unset POSTGRES_VERSION
  unset POSTGRES_NETWORK_FRONTEND_IP_ADDRESS
  unset POSTGRES_NETWORK_BACKEND_IP_ADDRESS
  unset POSTGRES_NETWORK_PORT
  unset POSTGRES_HOST
  unset POSTGRES_PORT
  unset POSTGRES_DB
  unset POSTGRES_USER
  unset POSTGRES_PASSWORD

  # >>>> Message
  unset RABBITMQ_VERSION
  unset RABBITMQ_NETWORK_FRONTEND_IP_ADDRESS
  unset RABBITMQ_NETWORK_BACKEND_IP_ADDRESS
  unset RABBITMQ_HOST
  unset RABBITMQ_PORT
  unset RABBITMQ_USER
  unset RABBITMQ_PASSWORD

  # >>>> Server
  unset APACHE_VERSION
  unset APACHE_NETWORK_FRONTEND_IP_ADDRESS
  unset APACHE_NETWORK_BACKEND_IP_ADDRESS
  unset APACHE_NETWORK_PORT
  unset APACHE_HOST
  unset APACHE_PORT
  unset APACHE_HEALTHCHECK_FILE

  unset NGINX_VERSION
  unset NGINX_NETWORK_FRONTEND_IP_ADDRESS
  unset NGINX_NETWORK_BACKEND_IP_ADDRESS
  unset NGINX_NETWORK_PORT
  unset NGINX_HOST
  unset NGINX_PORT
  unset NGINX_HEALTHCHECK_FILE

  # --------------------------------------------------------------------------------------------------------------------
  # Build
  # --------------------------------------------------------------------------------------------------------------------

  # --------------------------------------------------------------------------------------------------------------------
  # CDN ( Content Delivery Networks )
  # --------------------------------------------------------------------------------------------------------------------

  # --------------------------------------------------------------------------------------------------------------------
  # Docker - Containers
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Docker
  unset DOCKER_ENVIRONMENT
  unset DOCKER_WORKDIR
  unset DOCKER_NETWORK_FRONTEND_IPAM_CONFIG_SUBNET
  unset DOCKER_NETWORK_BACKEND_IPAM_CONFIG_SUBNET

  # >>>> Dockerfile
  unset DOCKERFILE_IMAGE_NAME
  unset DOCKERFILE_TAG_NAME

  # --------------------------------------------------------------------------------------------------------------------
  # Provider ( Cloud Service Providers )
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> AWS - CLI
  unset PYTHON_VERSION
  unset AWS_CLI_VERSION

  # >>>> AWS - S3
  unset AWS_S3_DOMAIN
  unset AWS_S3_KEY
  unset AWS_S3_SECRET
  unset AWS_S3_BUCKET
  unset AWS_S3_REGION
  unset AWS_S3_VERSION

  # >>>> AWS - SES
  unset AWS_SES_ACCESS_KEY
  unset AWS_SES_SECRET_KEY

  # >>>> GCP
  unset GCLOUD_PROJECT_ID
  unset GCLOUD_ARTIFACTS_DOCKER_LOCATION
  unset GCLOUD_ARTIFACTS_DOCKER_REPOSITORY_NAME
  unset GCLOUD_ARTIFACTS_DOCKER_REPOSITORY_DESCRIPTION
  unset GCLOUD_ARTIFACTS_DOCKER_IMAGE_NAME
  unset GCLOUD_ARTIFACTS_DOCKER_IMAGE_TAG

  # --------------------------------------------------------------------------------------------------------------------
  # Tools for VM ( Instance )
  # --------------------------------------------------------------------------------------------------------------------


  # --------------------------------------------------------------------------------------------------------------------
  # Utility
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Git
  unset GIT_REMOTE_ORIGIN_URL
  unset GIT_CONFIG_LOCAL_USER_NAME
  unset GIT_CONFIG_LOCAL_USER_EMAIL

  # >>>> Git - Branch ( scripts/utility/git/branch )
  unset BRANCH_NAME
  unset BRANCH_SHA
  unset BRANCH_REMOTE_SHA
  unset BRANCH_DEFAULT
  unset BRANCH_DEVELOP
  unset BRANCH_DEVELOP_REMOTE_SHA
  unset BRANCH_TEMP
  unset BRANCH_START
  unset BRANCH_BACK
  unset BRANCH_BACKUPS
  unset BRANCH_CHOSEN
  unset BRANCH_CREATE
  unset BRANCH_MERGED
  unset BRANCH_RELEASED
  unset BRANCH_VERSION
  unset MERGED_SHA
  unset VERSION_LIST
  unset VERSION_LATEST

  # >>>> Mail
  unset MAILER_NETWORK_BACKEND_IP_ADDRESS
  unset MAILER_NETWORK_HTTP_PORT
  unset MAILER_NETWORK_SMTP_PORT

  # >>>> PgAdmin
  unset PGADMIN_NETWORK_BACKEND_IP_ADDRESS
  unset PGADMIN_HOST
  unset PGADMIN_PORT
  unset PGADMIN_MAIL
  unset PGADMIN_PW

  echo
  echo "==============================================================================================================="
  echo "<<<<  END                                                                    $(date)"
  echo "==============================================================================================================="
  echo
  exit 0
}

# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Exit
# ----------------------------------------------------------------------------------------------------------------------

setExit() {
  echo
  echo "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<"
  echo "  EXIT                                                                      $(date)"
  echo "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<"
  echo
  # >>>> Security - temporary sudoers
  # SIGKILL skips every trap, so the deploy.sh EXIT trap that removes the temporary NOPASSWD sudoers
  # never runs from here. Call it directly when the caller defined it (ubuntu / WSL deploy.sh).
  if declare -F removeTempSudoers > /dev/null; then
    removeTempSudoers
  fi
  # >>>> Process
  kill -SIGKILL $$
  echo
  exit
}
