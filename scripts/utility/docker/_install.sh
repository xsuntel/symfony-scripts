#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Utility - Docker - Install
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Linux                      https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then
    # >>>> Docker
    echo ">>>> Docker - Packages"
    echo
    if [ -d /etc/apt/keyrings ]; then
      if [ ! -f /etc/apt/keyrings/docker.asc ]; then
        sudo install -m 0755 -d /etc/apt/keyrings

        # >>>> Docker - Add Docker's official GPG key:
        sudo apt update -y
        local addPackageList="ca-certificates curl gnupg"
        apt_install_packages "${addPackageList}"

        # >>>> Docker - Add the repository to Apt sources:

        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
        sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-${VERSION_CODENAME}}")
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF

        sudo apt update -y

        # >>>> Docker - Install packages

        local addPackageList="docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
        apt_install_packages "${addPackageList}"

        # >>>> Docker - Update a permission
        # -S, not -f: docker.sock is a socket, so the former -f test never matched. The socket keeps its packaged
        # root:docker 0660 mode — no chmod 666 (world-writable means root for every local user). newgrp is not
        # called either: inside a sourced script it starts a sub-shell and stalls the run.
        if [ -S /var/run/docker.sock ]; then
          if ! id -nG "${USER}" | grep -qw docker; then
            sudo usermod -aG docker "${USER}"
            echo "Group : [docker] added — log out and back in (or run 'newgrp docker' in a new shell)"
          fi
          echo
        fi
      fi
    fi
  fi

elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Mac - MacOS
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then
    # >>>> Docker
    echo ">>>> Docker - Packages"
    echo
  fi
  echo

elif [ "${PLATFORM_TYPE}" == "Windows" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Windows - WSL2
  # --------------------------------------------------------------------------------------------------------------------
  # >>>> Environment
  if [ "${ENVIRONMENT_NAME}" == "dev" ]; then
    # >>>> Docker
    echo ">>>> Docker - Packages"
    echo
  fi
  echo

else
  echo "Please check Operating System"
  setExit
fi
