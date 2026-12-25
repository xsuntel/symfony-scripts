#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Linux - Ubuntu - Security - AppArmor
# ----------------------------------------------------------------------------------------------------------------------
# Registers THIS checkout with the host-level AppArmor profiles - and does nothing else (2026-12-16).
#
# Ownership boundary:
#   ~/.claude (host common)  apparmor-utils, /etc/sysctl.d/99-apparmor-security.conf, the local/ overrides
#                            for usr.bin.wsdd / ubuntu_pro_esm_cache, and ONE profile per host executable:
#                            products-app-cron (root cron jobs), products-app-php-fpm, products-app-symfony.
#                            It also writes the base tunable /etc/apparmor.d/tunables/products-app, which ends
#                            in `include if exists <tunables/products-app.d>`.
#   this repository          one drop-in, /etc/apparmor.d/tunables/products-app.d/<project>, holding
#                            `@{PRODUCTS_APP_PATH}+=<this checkout>`. No profile, no sysctl, no local/ override.
#
# Why no profile of its own: AppArmor attaches one profile per executable. php-fpm8.5 and /usr/bin/symfony
# are host binaries, so a per-checkout profile for them is a second claimant - and with two claimants the
# kernel attaches NEITHER (info="conflicting profile attachments"; observed 2026-12-15: products-ai-*
# against products-app-* left php-fpm and symfony unconfined). The rules were identical apart from the
# names (comment-stripped diff, 2026-12-16); only the checkout path differs, so that is all a checkout
# contributes. The drop-in shape is the distribution's own: tunables/home + tunables/home.d/* (`+=`).
#
# Order-independent with ~/.claude and with every other checkout:
#   - each checkout writes only its own drop-in; ~/.claude writes only the base tunable
#   - host profiles not installed yet: the drop-in waits, and ~/.claude's module loads it with them
#   - host profiles installed: compile them against the new drop-in first, then reload; a failed compile
#     restores the previous drop-in, so a file that breaks the boot-time parse never stays behind
# Parser behaviour this relies on (apparmor_parser 5.0.2, scratch include dir, -Q, 2026-12-16):
#   `+=` with no earlier `=` fails the compile; a drop-in that uses `=` fails it too; a path listed twice
#   compiles to the identical policy; dotfiles and *.dpkg-old / *.dpkg-dist / *~ in the directory are skipped.
#
# app/ is an empty placeholder until tools/ide/tutorial.sh creates the webapp; until then this module
# reports "nothing to register" and touches nothing - no sudo either.
#
# Sourced helper: inherits ENVIRONMENT_NAME / PLATFORM_TYPE / PROJECT_PATH from deploy.sh. No bootstrap,
# no trap - temp files are removed explicitly.
# @see ./ABSTRACT.md - AppArmor section
# @see ~/.claude/scripts/deploy/dev/linux/ubuntu/security/_apparmor.sh - the host owner
# ----------------------------------------------------------------------------------------------------------------------

# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then

    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      echo ">>>> Linux - Security - AppArmor (checkout registration)"
      echo

      APPARMOR_PROJECT="symfony-scripts"
      APPARMOR_DST="/etc/apparmor.d"
      APPARMOR_DROPIN="${APPARMOR_DST}/tunables/products-app.d/${APPARMOR_PROJECT}"
      # Px order: products-app-symfony hands php-fpm over to products-app-php-fpm, so that one goes first.
      APPARMOR_HOST_PROFILES=(products-app-php-fpm products-app-symfony)
      # No legacy slot: this repository shipped no AppArmor module before 2026-12-16.
      APPARMOR_LEGACY=()
      APPARMOR_READY="yes"

      # ----------------------------------------------------------------------------------------------------------------
      # Guards
      # ----------------------------------------------------------------------------------------------------------------
      # Same capability test as the host module, then the app/ layout the profile rules assume. The path
      # must survive AppArmor's variable syntax: values split on whitespace and {}[]*?, read as glob.

      if [ ! -r /sys/module/apparmor/parameters/enabled ] || [ "$(cat /sys/module/apparmor/parameters/enabled 2>/dev/null)" != "Y" ]; then
        echo "AppArmor is not enabled on this kernel (WSL, container, or LSM disabled) - skipping."
        APPARMOR_READY="no"
      elif ! command -v apparmor_parser > /dev/null 2>&1; then
        echo "apparmor_parser is missing - install the 'apparmor' package first. Skipping."
        APPARMOR_READY="no"
      elif [ ! -f "${PROJECT_PATH}/app/bin/console" ]; then
        echo "No app/bin/console in ${PROJECT_PATH} - nothing to register."
        [ -f "${APPARMOR_DROPIN}" ] && echo "  [ WARN  ] Stale registration left from an earlier deploy: sudo rm ${APPARMOR_DROPIN} (./ABSTRACT.md)"
        APPARMOR_READY="no"
      else
        APPARMOR_CHECKOUT=$(realpath -e "${PROJECT_PATH}" 2>/dev/null)
        if [[ ! "${APPARMOR_CHECKOUT}" =~ ^/[A-Za-z0-9._/+-]+$ ]]; then
          echo "  [ WARN  ] Not registered - path not expressible in an AppArmor variable: ${APPARMOR_CHECKOUT}"
          APPARMOR_READY="no"
        fi
      fi

      if [ "${APPARMOR_READY}" == "yes" ]; then

        # --------------------------------------------------------------------------------------------------------------
        # Drop-in
        # --------------------------------------------------------------------------------------------------------------
        # Rewritten only when the content changes, so a re-run reloads nothing. The previous copy is kept
        # (the drop-ins are 0644) for the rollback below.

        APPARMOR_TMP=$(mktemp)
        printf '%s\n' \
          "# Generated by scripts/deploy/dev/linux/ubuntu/security/_apparmor.sh (${APPARMOR_PROJECT}) - do not edit by hand." \
          "# Adds this checkout to the host-level php-fpm / symfony profiles that ~/.claude installs." \
          "@{PRODUCTS_APP_PATH}+=${APPARMOR_CHECKOUT}" > "${APPARMOR_TMP}"

        APPARMOR_CHANGED="no"
        APPARMOR_BACKUP=""
        if cmp -s "${APPARMOR_TMP}" "${APPARMOR_DROPIN}"; then
          echo "  Unchanged : ${APPARMOR_DROPIN}"
        else
          APPARMOR_CHANGED="yes"
          if [ -f "${APPARMOR_DROPIN}" ]; then
            APPARMOR_BACKUP=$(mktemp)
            cat "${APPARMOR_DROPIN}" > "${APPARMOR_BACKUP}"
          fi
          sudo install -d -m 0755 -o root -g root "${APPARMOR_DROPIN%/*}"
          sudo install -m 0644 -o root -g root "${APPARMOR_TMP}" "${APPARMOR_DROPIN}"
          echo "  Written   : ${APPARMOR_DROPIN}"
        fi
        echo "  @{PRODUCTS_APP_PATH}+=${APPARMOR_CHECKOUT}"
        rm -f "${APPARMOR_TMP}"

        # The drop-in only counts once the base tunable includes the directory. A base written by a ~/.claude
        # module older than 2026-12-16 lists the checkouts itself and has no include line.
        if [ ! -f "${APPARMOR_DST}/tunables/products-app" ]; then
          echo "  [ INFO  ] tunables/products-app not written yet - ~/.claude's security/_apparmor.sh writes it and includes this drop-in."
        elif ! grep -qE '^[[:space:]]*include if exists <tunables/products-app\.d>' "${APPARMOR_DST}/tunables/products-app"; then
          echo "  [ WARN  ] tunables/products-app has no 'include if exists <tunables/products-app.d>' - this drop-in stays inert"
          echo "            until ~/.claude's security/_apparmor.sh (2026-12-16 or later) runs."
        fi
        echo

        # --------------------------------------------------------------------------------------------------------------
        # Host profiles
        # --------------------------------------------------------------------------------------------------------------
        # A tunable is compiled into each profile at load time, so a changed drop-in only applies after a
        # reload. Compile every installed host profile first (-Q = skip-kernel-load) and reload only when
        # all pass; otherwise put the previous drop-in back. Never `systemctl restart apparmor` - stopping
        # it strips confinement off every running process (./ABSTRACT.md).

        APPARMOR_INSTALLED=()
        for APPARMOR_PROFILE in "${APPARMOR_HOST_PROFILES[@]}"; do
          [ -f "${APPARMOR_DST}/${APPARMOR_PROFILE}" ] && APPARMOR_INSTALLED+=("${APPARMOR_PROFILE}")
        done

        if [ "${#APPARMOR_INSTALLED[@]}" -eq 0 ]; then
          echo "  [ INFO  ] Host profiles not installed (${APPARMOR_HOST_PROFILES[*]}) - ~/.claude installs them; nothing to reload."
        elif [ "${APPARMOR_CHANGED}" == "no" ]; then
          echo "  Host profiles already built with this drop-in - no reload."
        else
          APPARMOR_FAILED=""
          for APPARMOR_PROFILE in "${APPARMOR_INSTALLED[@]}"; do
            sudo apparmor_parser -Q -T "${APPARMOR_DST}/${APPARMOR_PROFILE}" > /dev/null || APPARMOR_FAILED+=" ${APPARMOR_PROFILE}"
          done

          if [ -n "${APPARMOR_FAILED}" ]; then
            echo "  [ WARN  ] Fails to compile with this drop-in:${APPARMOR_FAILED} - restoring the previous drop-in."
            if [ -n "${APPARMOR_BACKUP}" ]; then
              sudo install -m 0644 -o root -g root "${APPARMOR_BACKUP}" "${APPARMOR_DROPIN}"
            else
              sudo rm -f "${APPARMOR_DROPIN}"
            fi
          else
            for APPARMOR_PROFILE in "${APPARMOR_INSTALLED[@]}"; do
              sudo apparmor_parser -r -T -W "${APPARMOR_DST}/${APPARMOR_PROFILE}" && echo "  Reloaded  : ${APPARMOR_PROFILE}"
            done
          fi
        fi
        [ -n "${APPARMOR_BACKUP}" ] && rm -f "${APPARMOR_BACKUP}"

        # securityfs is world-readable - no sudo. "Loaded" is not "attached": attachment conflicts and the
        # php-fpm label are host-wide and reported by ~/.claude (its _apparmor.sh summary and status.sh).
        for APPARMOR_PROFILE in "${APPARMOR_HOST_PROFILES[@]}"; do
          APPARMOR_MODE="not loaded"
          for APPARMOR_FILE in /sys/kernel/security/apparmor/policy/profiles/*/name; do
            if [ "$(cat "${APPARMOR_FILE}" 2>/dev/null)" == "${APPARMOR_PROFILE}" ]; then
              APPARMOR_MODE=$(cat "${APPARMOR_FILE%/name}/mode" 2>/dev/null)
              break
            fi
          done
          printf '  %-24s %s\n' "${APPARMOR_PROFILE}" "${APPARMOR_MODE}"
        done
        echo

      fi

      # ----------------------------------------------------------------------------------------------------------------
      # Legacy slot
      # ----------------------------------------------------------------------------------------------------------------
      # Reported whether or not this checkout registered: a leftover claimant keeps the host profiles from
      # attaching at all, for every checkout.

      APPARMOR_FOUND=()
      for APPARMOR_FILE in "${APPARMOR_LEGACY[@]}"; do
        [ -f "${APPARMOR_DST}/${APPARMOR_FILE}" ] && APPARMOR_FOUND+=("${APPARMOR_DST}/${APPARMOR_FILE}")
      done
      if [ "${#APPARMOR_FOUND[@]}" -gt 0 ]; then
        echo "  [ WARN  ] Legacy per-checkout slot still installed - it claims the host executables, so neither profile attaches:"
        printf '              %s\n' "${APPARMOR_FOUND[@]}"
        echo "            ~/.claude's security/_apparmor.sh removes it after a y/N prompt (by hand: ./ABSTRACT.md)."
        echo
      fi

      unset APPARMOR_PROJECT APPARMOR_DST APPARMOR_DROPIN APPARMOR_HOST_PROFILES APPARMOR_LEGACY APPARMOR_READY
      unset APPARMOR_CHECKOUT APPARMOR_TMP APPARMOR_CHANGED APPARMOR_BACKUP APPARMOR_INSTALLED APPARMOR_PROFILE
      unset APPARMOR_FAILED APPARMOR_MODE APPARMOR_FILE APPARMOR_FOUND

    fi
fi
