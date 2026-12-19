#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Mac - MacOS - Network
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Darwin" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Mac - MacOS
    # ------------------------------------------------------------------------------------------------------------------
    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then
      # >>>> Hosts
      local PROJECT_HOST_NAME
      PROJECT_HOST_NAME=$(grep -i "localhost" /etc/hosts | awk '{print $2}' | head -n 1)
      if [ ! "${PROJECT_HOST_NAME}" ]; then
        # /etc/hosts is root-owned; sudo -n uses a cached credential or fails instead of prompting for a password.
        if ! echo $'\n127.0.0.1 localhost' | sudo -n tee -a /etc/hosts >/dev/null 2>&1; then
          echo "[ SKIP ] /etc/hosts needs root - run manually: echo '127.0.0.1 localhost' | sudo tee -a /etc/hosts"
        fi
        echo
      fi

      echo ">>>> Mac - Hosts"
      echo
      grep -v '#' /etc/hosts
      echo

      # ----------------------------------------------------------------------------------------------------------------
      # Platform - Mac - MacOS
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> Mac - Network - Firewall"
      echo

      # Application Firewall global state — read-only status query, so no sudo (avoids a password prompt)
      /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
      echo

    fi
else
  echo "Please check Operating System"
  setExit
fi
