#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Prod - AWS - CLI
# ----------------------------------------------------------------------------------------------------------------------

echo ">>>> AWS - CLI"
echo

# >>>> Platform                      https://docs.aws.amazon.com/ko_kr/cli/latest/userguide/getting-started-install.html
if [ "${PLATFORM_TYPE}" == "Linux" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Linux
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Python
  local addPackageList="python3-pip awscli"
  for pkgItem in ${addPackageList}; do
    local APT_PKG_INFO
    APT_PKG_INFO=$(dpkg -l | grep -i "${pkgItem}" | awk '{print $2}' | cut -d ':' -f1 | awk "/^${pkgItem}$/")
    if [ "${APT_PKG_INFO}" != "${pkgItem}" ]; then
      sudo apt install -y "${pkgItem}"
      echo
    fi
  done

  # >>>> AWS - CLI

  # >>>> AWS - Keyscripts/deploy/prod/aws/base/_s3.sh

elif [ "${PLATFORM_TYPE}" == "Darwin" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Mac - MacOS
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Python
  local PYTHON_PKG
  PYTHON_PKG=$(brew list | grep python)
  if [ "${PYTHON_PKG}" ]; then
    echo "Python has been installed"
  else
    brew install python
  fi
  echo

  # >>>> AWS - CLI
  # Homebrew instead of the system .pkg installer, which needs sudo (password prompt) to write under /usr/local.
  # command -v also recognises an existing .pkg install, so it is not reinstalled.
  if command -v aws >/dev/null 2>&1; then
    aws --version
  else
    brew install awscli
  fi
  echo

  # >>>> AWS - Key for Remote EC2
  # The key lives under $HOME and is user-owned, so no sudo is needed.
  if [ -f "${HOME}/aws/aws-key/metacoding-aws-key.cer" ]; then
    chmod 700 "${HOME}/aws/aws-key/metacoding-aws-key.cer"
  fi

elif [ "${PLATFORM_TYPE}" == "Windows" ]; then
  # --------------------------------------------------------------------------------------------------------------------
  # Platform - Windows - WSL2
  # --------------------------------------------------------------------------------------------------------------------

  # >>>> Python

  # >>>> AWS - CLI

  # >>>> AWS - Key

  echo - n
else
  echo "Please check Operating System"
  setExit
fi

aws configure list
echo
