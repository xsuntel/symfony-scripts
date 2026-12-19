#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Linux - Ubuntu - Booting - systemd - service
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then

    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      # ----------------------------------------------------------------------------------------------------------------
      # systemd - service
      # ----------------------------------------------------------------------------------------------------------------

      echo ">>>> Linux - Service"
      echo

      # rc-local.service has no [Install] section on purpose, so `systemctl enable` cannot work on it:
      # systemd-rc-local-generator pulls it into multi-user.target whenever /etc/rc.local exists and is executable.
      # daemon-reload re-runs the generator, so the unit is wired for the next boot without an enable step.
      sudo cp -fv "${PROJECT_PATH}/scripts/deploy/dev/linux/ubuntu/environment/etc/rc.local" /etc/rc.local
      sudo chmod 755 /etc/rc.local
      sudo systemctl daemon-reload
      echo

      if [ "$(systemctl is-active rc-local.service)" != "active" ]; then
        sudo systemctl start rc-local.service
      fi
      sudo systemctl status rc-local.service --no-pager
      echo
      echo

      if [ -f /etc/xdg/autostart/org.gnome.SettingsDaemon.Smartcard.desktop ]; then
        systemctl --user mask org.gnome.SettingsDaemon.Smartcard.service
      fi

      if [ -f /etc/xdg/autostart/org.gnome.SettingsDaemon.Wacom.desktop ]; then
        systemctl --user mask org.gnome.SettingsDaemon.Wacom.service
      fi
      echo

    fi
else
  echo "Please check Operating System"
  setExit
fi
