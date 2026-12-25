#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Windows - WSL - Packages
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Linux - Ubuntu
    # ------------------------------------------------------------------------------------------------------------------
    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      echo ">>>> Linux - Packages - Install default applications"
      echo

      # >>>> Packages - ibus-hangul excluded — WSL has no desktop session; input methods are handled by Windows
      local addPackageList="curl git wget unzip net-tools lsof shfmt shellcheck"
      apt_install_packages "${addPackageList}"
      echo

      # >>>> Packages - Remove default applications — desktop-only sections omitted (no desktop session on WSL)

      service --status-all | grep '\[ + \]'
      echo

    fi
else
  echo "Please check Operating System"
  setExit
fi
