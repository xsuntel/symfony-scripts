#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - Permissions    https://symfony.com/doc/current/setup/file_permissions.html
# ----------------------------------------------------------------------------------------------------------------------
# The single authority for Symfony var/ permissions (SoT: ~/.claude/output-styles/utility-shell-script-style.md).
#
# - Write access is opened on var/ ONLY. The rest of the app tree stays owned by the deploy user, so a compromised
#   PHP process cannot rewrite src/, config/ or vendor/.
# - Two ACL passes with `u:` entries and `X`: `-dR` sets the default ACL inherited by files created later (cache,
#   logs), `-R` fixes what already exists. No chmod 777 / chmod -R 775 fallback.
# - The deploy user is NOT added to the web server group — the ACL already grants it rwX on var/.

# >>>> App
if [ -d app ]; then
  (
    cd app || return
    if [ -f bin/console ]; then
      # ----------------------------------------------------------------------------------------------------------------
      # E) Fixing File Permissions
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - Fixing File Permissions"
      echo

      if [ "${PLATFORM_TYPE}" == "Linux" ]; then
        if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
          # Verbatim from the Symfony file-permissions docs; pgrep cannot reproduce the
          # "first non-root web server user" selection this relies on.
          # shellcheck disable=SC2009
          HTTPDUSER="$(ps axo user,comm | grep -E '[a]pache|[h]ttpd|[_]www|[w]ww-data|[n]ginx' | grep -v root | head -1 | cut -d\  -f1)"

          # An empty user would turn `u::rwX` into the owning-user entry and silently grant nothing to the web server.
          if [ -z "${HTTPDUSER}" ]; then
            echo "[ ERROR ] No running web server user found (apache / httpd / _www / www-data / nginx)"
            echo "          Start PHP-FPM or Nginx first, then re-run this step."
            setExit
          fi
          echo "Web server user : ${HTTPDUSER}"
          echo

          # >>>> ACL tooling
          apt_install_packages "acl"
          if ! command -v setfacl > /dev/null 2>&1; then
            echo "[ ERROR ] setfacl is not available — install the 'acl' package"
            setExit
          fi

          mkdir -p var

          sudo setfacl -dR -m u:"${HTTPDUSER}":rwX -m u:"$(whoami)":rwX ./var
          sudo setfacl -R  -m u:"${HTTPDUSER}":rwX -m u:"$(whoami)":rwX ./var
          echo
        fi

      elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
        # The macOS dev machine runs `symfony serve` as the login user, which already owns var/.
        echo "Skip : macOS — var/ is owned by the user running the local web server"
        echo

      else
        echo "Please check Operating System"
        setExit
      fi

    else
      echo "[ ERROR ] There is not a command : app/bin/console"
      setExit
    fi
  )
fi
