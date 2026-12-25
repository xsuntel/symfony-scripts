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

      echo ">>>> Linux - Packages - Install default applications"
      echo

      # >>>> Packages
      local addPackageList="curl git wget unzip net-tools ibus-hangul shfmt shellcheck"
      apt_install_packages "${addPackageList}"
      echo

      echo ">>>> Linux - Packages - Remove default applications"
      echo

      # >>>> Packages - Remove kdump-tools
      delPackageList="kdump-tools crash kexec-tools"
      apt_purge_packages "${delPackageList}"

      # >>>> Packages - Remove default applications
      delPackageList="gnome-mahjongg gnome-sudoku aisleriot tss speech-dispatcher"
      apt_purge_packages "${delPackageList}"

      # >>>> Packages - Disable gnome-shell extensions            https://manpages.ubuntu.com/manpages/focal/en/man1/gsettings.1.html
      delPackageList="evolution evolution-common evolution-plugins evolution-data-server"
      apt_purge_packages "${delPackageList}"

      if [ -d ~/.local/share/gnome-shell/extensions ]; then
        # Glob the directory rather than parsing ls — an extension name may contain whitespace.
        # The -d test also skips the unexpanded glob when no extension is installed.
        for ext in ~/.local/share/gnome-shell/extensions/*/; do
          [ -d "${ext}" ] || continue
          gnome-shell-extension-tool -d "$(basename "${ext}")"
        done
      fi
      gsettings set org.gnome.shell disable-user-extensions true
      echo

      service --status-all | grep '\[ + \]'
      echo

    fi
else
  echo "Please check Operating System"
  setExit
fi
