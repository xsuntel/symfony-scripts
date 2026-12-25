#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - OPcache                    https://symfony.com/doc/current/deployment.html
# ----------------------------------------------------------------------------------------------------------------------
# prod runs with `opcache.validate_timestamps=0`, so PHP-FPM never checks a compiled file again. Only tearing down the
# master process (or an explicit reset) clears that cache.
#
# The prod deploy.sh restarts FPM in setPhp(), which runs before setBuild() swaps vendor/ and var/cache - without this
# step the pool keeps serving the previous release's bytecode. Source it after _permissions.sh, so the var/ ACLs are in
# place when the new workers start.
#
# A restart is used instead of opcache_reset() because that needs a web endpoint, which would let anyone who can reach
# it throw away the whole cache.
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Environment - dev keeps validate_timestamps=1, so its FPM picks changes up on its own.
if [ "${ENVIRONMENT_NAME}" == "prod" ]; then

  # >>>> Platform
  if [ "${PLATFORM_TYPE}" == "Linux" ]; then

    if [ -z "${PHP_VERSION:-}" ]; then
      echo "[ ERROR ] PHP_VERSION is empty - check .env.app"
      setExit
    else
      PHP_FPM_UNIT="php${PHP_VERSION}-fpm"

      # An absent unit means FPM is not how this host serves the app (containers run it under their own supervisor) -
      # skip instead of failing the deploy.
      if systemctl list-unit-files "${PHP_FPM_UNIT}.service" 2>/dev/null | grep -q "${PHP_FPM_UNIT}.service"; then
        echo ">>>> PHP - Symfony Framework - Deployment - OPcache - Restart ${PHP_FPM_UNIT}"
        echo

        # restart, not reload: SIGUSR2 recycles the workers but keeps the master and the OPcache shared memory it owns.
        sudo systemctl restart "${PHP_FPM_UNIT}"
        sudo systemctl status "${PHP_FPM_UNIT}" --no-pager | head -5
        echo
      else
        echo "${PHP_FPM_UNIT}.service is not installed - skipping OPcache invalidation."
        echo
      fi

      unset PHP_FPM_UNIT
    fi

  else
    # macOS is a development platform here; prod does not run on it.
    echo "OPcache invalidation is only wired for Linux - skipping on ${PLATFORM_TYPE}."
    echo
  fi

fi
