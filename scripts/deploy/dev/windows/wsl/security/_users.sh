#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Windows - WSL - Security - users
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then

    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      echo ">>>> Linux - Security - Users"
      echo

      # >>>> User - profile

      PROFILE_PATH="/etc/profile"
      if ! grep -q "umask 022" "${PROFILE_PATH}"; then
        # tee rather than `bash -c "cat >> ${PROFILE_PATH}"` — the nested shell re-parsed the path,
        # so any space in it would have split into two arguments and appended to the wrong file.
        sudo tee -a "${PROFILE_PATH}" > /dev/null <<-EOF
# Default File Creation Mask
umask 022
EOF
        echo "${PROFILE_PATH} -> umask 022 "
      fi

      # >>>> User - bashrc

      BASHRC_PATH="${HOME}/.bashrc"
      if ! grep -q "umask 022" "${BASHRC_PATH}"; then
        cat >> "${BASHRC_PATH}" <<-EOF
# Default File Creation Mask
umask 022
EOF
        echo "${BASHRC_PATH} -> umask 022"
      fi

      # >>>> Group — no hand-over to the web server group (www-data). Symfony var/ access is granted with ACLs by
      #      scripts/bundle/app/symfony/config/_permissions.sh, the single authority (SoT [MUST]).

      # >>>> User - Application
      local delUserList="list sync games news uucp uuidd irc speech-dispatcher"
      userdel_accounts "${delUserList}"

      # >>>> User - Network
      local delUserList="ftp tcpdump snmp snmpd mail proxy sssd"
      userdel_accounts "${delUserList}"

      # >>>> User - Full-Stack
      # Intentionally empty: redis / postgres / rabbitmq / epmd are the service accounts that natively installed
      # bundles (scripts/bundle/**) run as. Deleting them breaks those services (SoT [MUST]).

    fi
fi
