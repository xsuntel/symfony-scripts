#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Console - Database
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

# ----------------------------------------------------------------------------------------------------------------------
# Helpers
# ----------------------------------------------------------------------------------------------------------------------

# Echoes the names (space-separated) held by a DoctrineBundle container parameter — `doctrine.connections` or
# `doctrine.entity_managers`, both maps of name => service id. Empty when the bundle is missing or the call fails.
# Must run from app/. JSON is parsed with PHP because jq is not a project dependency; both the
# {"<param>": {...}} and the bare {...} output shapes are accepted.
#
# $1 : parameter name
doctrine_names() {
  # shellcheck disable=SC2016  # the single-quoted PHP code is meant for PHP, not for the shell
  symfony console debug:container --parameter="$1" --format=json 2>/dev/null \
    | php -r '$j = json_decode(stream_get_contents(STDIN), true);
              $v = is_array($j) && isset($j[$argv[1]]) ? $j[$argv[1]] : $j;
              if (is_array($v)) { echo implode(" ", array_keys($v)); }' "$1"
}

# >>>> Environment

setEnvironment() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ENV ] ${PLATFORM_TYPE} - ${PLATFORM_PROCESSOR}"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
  echo

  # >>>> Import a project file
  if [ -f "${PROJECT_PATH}"/scripts/_environment.sh ]; then
    source "${PROJECT_PATH}"/scripts/_environment.sh
  else
    echo "Please check a file : ./scripts/_environment.sh"; exit 1
  fi
}

# >>>> Platform

setPlatform() {
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Platform"
  echo -e "----------------------------------------------------------------------------------------------------------\n"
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
  echo -e "----------------------------------------------------------------------------------------------------------"
  echo -e "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Bundle - App - Packages"
  echo -e "----------------------------------------------------------------------------------------------------------\n"

  # >>>> Migrate
  if [ -d app ]; then
    (
      cd app || return
      # >>>> PHP - Symfony Command
      if [ -f bin/console ]; then

        # >>>> Select one of some environments
        PS3="Menu: "
        select num in "clear" "create" "update" "migrate" "validate" "status" "exit"; do
          case "${REPLY}" in
          1)
            DOCTRINE_COMMAND="clear"
            break
            ;;
          2)
            DOCTRINE_COMMAND="create"
            break
            ;;
          3)
            DOCTRINE_COMMAND="update"
            break
            ;;
          4)
            DOCTRINE_COMMAND="migrate"
            break
            ;;
          5)
            DOCTRINE_COMMAND="validate"
            break
            ;;
          6)
            DOCTRINE_COMMAND="status"
            break
            ;;
          7)
            echo "exit()"
            exit
            ;;
          *)
            echo "[ ERROR ] Unknown Command"
            exit
            ;;
          esac
        done
        echo

        # --------------------------------------------------------------------------------------------------------------
        # 1) Clear
        # --------------------------------------------------------------------------------------------------------------
        if [ "${DOCTRINE_COMMAND}" == "clear" ]; then
          echo ">>>> Clear: Remove migrations files"
          echo

          if [ -d migrations ]; then
            rm -rfv migrations/*
          fi
          echo

          echo ">>>> Clear: Update the current schema into a new single migration"
          echo

          symfony console doctrine:migrations:dump-schema
          echo

          echo ">>>> Clear: Clean Up the Database Tables/Schema"
          echo

          symfony console doctrine:migrations:rollup
          echo

        # --------------------------------------------------------------------------------------------------------------
        # 2) Create
        # --------------------------------------------------------------------------------------------------------------
        elif [ "${DOCTRINE_COMMAND}" == "create" ]; then
          # Connection names come from the app's own doctrine.yaml (not a hard-coded list), so this works for a
          # single `default` connection and for multi-connection setups alike.
          local CONNECTION_NAMES
          CONNECTION_NAMES=$(doctrine_names "doctrine.connections")
          if [ -z "${CONNECTION_NAMES}" ]; then
            echo "[ ERROR ] No Doctrine connection found — is doctrine/doctrine-bundle installed and configured?"
            setExit
          fi

          local CONNECTION_NAME
          for CONNECTION_NAME in ${CONNECTION_NAMES}; do
            echo ">>>> Creating the Database - connection : ${CONNECTION_NAME}"
            echo

            symfony console doctrine:database:create --if-not-exists --connection="${CONNECTION_NAME}"
            echo
          done

        # --------------------------------------------------------------------------------------------------------------
        # 3) Update
        # --------------------------------------------------------------------------------------------------------------
        elif [ "${DOCTRINE_COMMAND}" == "update" ]; then
          # ⚠️ schema:update --force bypasses migrations — dev only; production changes go through `migrate`.
          if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
            echo "[ ERROR ] 'update' is refused in prod — schema:update --force bypasses migrations. Use 'migrate'."
            setExit
          fi

          local ENTITY_MANAGER_NAMES
          ENTITY_MANAGER_NAMES=$(doctrine_names "doctrine.entity_managers")
          if [ -z "${ENTITY_MANAGER_NAMES}" ]; then
            echo "[ ERROR ] No Doctrine entity manager found — is doctrine/doctrine-bundle installed and configured?"
            setExit
          fi

          local ENTITY_MANAGER_NAME
          for ENTITY_MANAGER_NAME in ${ENTITY_MANAGER_NAMES}; do
            echo ">>>> Updating the Database Tables/Schema - entity manager : ${ENTITY_MANAGER_NAME}"
            echo

            symfony console doctrine:schema:update --em="${ENTITY_MANAGER_NAME}" --force
            echo
          done

        # --------------------------------------------------------------------------------------------------------------
        # 4) Migrate
        # --------------------------------------------------------------------------------------------------------------
        elif [ "${DOCTRINE_COMMAND}" == "migrate" ]; then
          echo ">>>> Updating the Database Tables/Schema"
          echo

          symfony console doctrine:migration:current
          #symfony console doctrine:migration:diff --allow-empty-diff --from-empty-schema
          echo

          echo ">>>> Updating the Database Tables/Schema"
          echo

          symfony console make:migration
          echo

          echo ">>>> Updating the Database Tables/Schema"
          echo

          symfony console doctrine:migration:migrate --no-interaction
          echo

        # --------------------------------------------------------------------------------------------------------------
        # 5) Validate
        # --------------------------------------------------------------------------------------------------------------
        elif [ "${DOCTRINE_COMMAND}" == "validate" ]; then
          echo ">>>> Updating the Database Tables/Schema"
          echo

          symfony console doctrine:schema:validate
          echo

        # --------------------------------------------------------------------------------------------------------------
        # 6) Status
        # --------------------------------------------------------------------------------------------------------------
        elif [ "${DOCTRINE_COMMAND}" == "status" ]; then
          echo ">>>> Updating the Database Tables/Schema"
          echo

          symfony console doctrine:migrations:status
        fi
        echo

        echo ">>>> Migrations: Check a list"
        echo

        symfony console doctrine:migration:list
        echo

      else
        echo "[ ERROR ] There is not a command : app/bin/console"
        exit
      fi
    )
  else
    echo "[ ERROR ] There is not a folder : app"
    setExit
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
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Build - App"
  echo "---------------------------------------------------------------------------------------------------------------"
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
# Tools for VM ( Instance )
# ----------------------------------------------------------------------------------------------------------------------

setTools() {
  echo "---------------------------------------------------------------------------------------------------------------"
  echo "[ ${ENVIRONMENT_NAME} ] ${PLATFORM_TYPE} - Tools for VM ( Instance )"
  echo "---------------------------------------------------------------------------------------------------------------"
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
#setTools

# ----------------------------------------------------------------------------------------------------------------------
# Utility
# ----------------------------------------------------------------------------------------------------------------------
setUtility

# ----------------------------------------------------------------------------------------------------------------------
# END
# ----------------------------------------------------------------------------------------------------------------------

setEnd
