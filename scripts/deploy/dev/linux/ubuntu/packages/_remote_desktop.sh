#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Linux - Ubuntu - Packages
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
    # ------------------------------------------------------------------------------------------------------------------
    # Platform - Linux - Ubuntu
    # ------------------------------------------------------------------------------------------------------------------
    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      # >>>> Packages - Remove gnome-remote-desktop
      local delPackageList="gnome-remote-desktop"
      apt_purge_packages "${delPackageList}"

      local delUserList="gnome-remote-desktop"
      userdel_accounts "${delUserList}"

      if [ -f /etc/xdg/autostart/org.gnome.SettingsDaemon.Sharing.desktop ]; then
        systemctl --user mask org.gnome.SettingsDaemon.Sharing.service
      fi

    fi
else
  echo "Please check Operating System"
  setExit
fi
