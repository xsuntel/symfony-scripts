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

      # >>>> Packages - Remove openssh-server
      local SSHD_STATUS
      SSHD_STATUS=$(systemctl is-active sshd)
      if [ "${SSHD_STATUS}" == "active" ]; then
        sudo systemctl stop sshd
        sudo systemctl disable sshd
      fi
      echo

      local delPackageList="openssh-server telnet telnetd sssd sssd-common ldap-utils openvpn"
      apt_purge_packages "${delPackageList}"

      # >>>> Packages - Remove related network packages
      local delPackageList="putty putty-tools nmap remmina modemmanager amagent openvpn"
      apt_purge_packages "${delPackageList}"

    fi
else
  echo "Please check Operating System"
  setExit
fi
