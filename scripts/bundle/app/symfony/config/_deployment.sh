#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - Deployment                 https://symfony.com/doc/current/deployment.html
# ----------------------------------------------------------------------------------------------------------------------

# >>>> App
if [ -d app ]; then
  (
    cd app || return
    if [ -f bin/console ]; then

      # ----------------------------------------------------------------------------------------------------------------
      # A) Check Requirements
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - A) Check Requirements"
      echo

      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        echo "Prod Environment"
        echo

        # Symfony CLI check instead of `composer require symfony/requirements-checker`, which rewrote
        # composer.{json,lock} on every deploy and shipped the checker as a runtime dependency.
        # Informational only: for the container build this is the HOST PHP, not the image's.
        if command -v symfony > /dev/null 2>&1; then
          symfony check:requirements || echo "[ WARN ] Requirements check reported problems — review the output above"
        else
          echo "[ WARN ] Symfony CLI not found — skipping the requirements check"
        fi

      elif [ "${ENVIRONMENT_NAME}" == "dev" ]; then
        echo "Dev Environment"
      else
        echo "Test Environment"
      fi
      echo

      # ----------------------------------------------------------------------------------------------------------------
      # B) Install/Update your Vendors
      # ----------------------------------------------------------------------------------------------------------------
      # Runs BEFORE the env-var step (the Symfony docs list it after): `composer dump-env` is a Symfony Flex
      # command, so on a fresh checkout with no vendor/ it does not exist yet.
      echo ">>>> PHP - Symfony Framework - Deployment - B) Install/Update your Vendors"
      echo

      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        APP_ENV=prod APP_DEBUG=0 composer install --no-dev --optimize-autoloader
      else
        APP_ENV=dev  APP_DEBUG=1 composer install --ignore-platform-req=ext-redis --ignore-platform-req=ext-amqp --ignore-platform-req=ext-pdo_pgsql
      fi
      echo

      # ----------------------------------------------------------------------------------------------------------------
      # C) Configure your Environment Variables
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - C) Configure your Environment Variables"
      echo

      # >>>> PHP - Symfony Framework - .env files
      # dev no longer runs `composer dump-autoload --no-dev --classmap-authoritative`: placed after the install it
      # would drop the dev bundles from the autoloader, and before it the install regenerated the autoloader anyway.
      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        ls -ltr .env.prod*
        echo

        APP_ENV=prod APP_DEBUG=0 composer dump-env prod
        echo

      elif [ "${ENVIRONMENT_NAME}" == "dev" ]; then
        ls -ltr .env.dev*
        echo

      else
        ls -ltr .env.*
      fi
      echo

      # ----------------------------------------------------------------------------------------------------------------
      # D) Clear your Symfony Cache
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - D) Clear your Symfony Cache"
      echo

      # >>>> PHP - Symfony Framework - Clear cache
      # Absolute paths with :? so an unset PROJECT_PATH aborts instead of deleting from the cwd.
      if [ -d var/cache ]; then
        if [ "${PLATFORM_TYPE}" == "Linux" ]; then
          if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
            sudo rm -rf "${PROJECT_PATH:?}/app/var/cache"/*
          else
            rm -rf "${PROJECT_PATH:?}/app/var/cache"/*
          fi
        else
          rm -rf "${PROJECT_PATH:?}/app/var/cache"/*
        fi
      else
        mkdir -p var/cache
      fi

      if [ -d var/log ]; then
        if [ "${PLATFORM_TYPE}" == "Linux" ]; then
          if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
            sudo rm -rf "${PROJECT_PATH:?}/app/var/log"/*
          else
            rm -rf "${PROJECT_PATH:?}/app/var/log"/*
          fi
        else
          rm -rf "${PROJECT_PATH:?}/app/var/log"/*
        fi
      else
        mkdir -p var/log
      fi

      if [ -d var/sessions ]; then
        if [ "${PLATFORM_TYPE}" == "Linux" ]; then
          if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
            sudo rm -rf "${PROJECT_PATH:?}/app/var/sessions"/*
          else
            rm -rf "${PROJECT_PATH:?}/app/var/sessions"/*
          fi
        else
          rm -rf "${PROJECT_PATH:?}/app/var/sessions"/*
        fi
      else
        mkdir -p var/sessions
      fi

      # >>>> PHP - Symfony Framework - Clear cache
      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        APP_ENV=prod APP_DEBUG=0 php bin/console cache:clear --no-warmup --no-optional-warmers
      else
        APP_ENV=dev  APP_DEBUG=1 php bin/console cache:clear
      fi
      echo

      # No chown / chmod here: _permissions.sh is the single authority for var/ permissions (ACLs). A recursive chmod
      # would also mark cache and log files executable, and chown without sudo fails on files the web server created.

    else
      echo "[ ERROR ] There is not a command : app/bin/console"
      setExit
    fi
  )
fi
