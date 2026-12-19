#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Windows - WSL - Cron
# ----------------------------------------------------------------------------------------------------------------------
# Manages this project's OWN cron jobs only — installed and refreshed independently of every other repository's
# cron (ownership boundary settled 2026-12-16).
#
#   Owns         : the `symfony-scripts cron` section of the user's crontab · /usr/local/libexec/symfony-scripts/ ·
#                  /tmp/symfony-scripts-sw-*.lock
#   Does not own : host-wide cron — /etc/cron.allow · /etc/cron.deny, the root jobs (sw-ubuntu-var-logs ·
#                  hw-memory-usage), Claude transcript and Docker reports. The same-path `_crontab.sh` of ~/.claude
#                  owns those through /etc/cron.d/claude-common and its `claude-common` crontab section. Until then this
#                  file wrote /etc/cron.allow and its own /etc/cron.d/symfony-scripts, so host jobs ran once per repository.
#
# Independence rules — break one and another repository's deployment erases this project's jobs (or the reverse),
# or the jobs skip each other.
#   1. Touch only this project's crontab section. Legacy cleanup runs only OUTSIDE every managed section
#      (`# >>>> BEGIN … cron` to `# >>>> END … cron`). Until 2026-12-16 this file deleted every crontab line that
#      mentioned sw-symfony-var-logs.sh or ubuntu-var-logs.sh — including the jobs other repositories own.
#   2. Executables live in /usr/local/libexec/symfony-scripts/. Same-named copies in /usr/local/bin were overwritten by
#      whichever repository deployed last.
#   3. Lock files carry the project name. A shared /tmp/sw-*.lock makes `flock -n` silently skip another repository's
#      job scheduled for the same minute.
# Same content as the linux/ubuntu twin except for source paths (both reworked 2026-12-16).
# @see scripts/deploy/dev/windows/wsl/environment/ABSTRACT.md — `_crontab.sh` row
# ----------------------------------------------------------------------------------------------------------------------
# >>>> Platform
if [ "${PLATFORM_TYPE}" == "Linux" ]; then

    # >>>> Environment
    if [ "${ENVIRONMENT_NAME}" == "dev" ]; then

      # ----------------------------------------------------------------------------------------------------------------
      # Cron
      # ----------------------------------------------------------------------------------------------------------------

      echo ">>>> Linux - Cron (symfony-scripts)"
      echo

      CRON_PROJECT="symfony-scripts"

      # ----------------------------------------------------------------------------------------------------------------
      # Cron - Copy Files
      # ----------------------------------------------------------------------------------------------------------------
      # `install`, not `cp`: it forces root ownership and mode 0755. The job runs from the user's crontab, but neither
      # the user nor an agent running as that user can edit the installed copy, so a repository change reaches cron
      # only when a person re-runs the deployment.

      CRON_BIN_SRC="${PROJECT_PATH}/scripts/deploy/dev/windows/wsl/environment/usr/local/bin"
      CRON_BIN_DST="/usr/local/libexec/${CRON_PROJECT}"

      # User cron jobs — they touch only user-owned files inside this checkout (no sudo at run time).
      CRON_USER_SCRIPTS=(
        "sw-symfony-var-logs.sh"
      )

      sudo install -d -m 0755 -o root -g root "${CRON_BIN_DST}"

      for CRON_SCRIPT in "${CRON_USER_SCRIPTS[@]}"; do
        if [ -f "${CRON_BIN_SRC}/${CRON_SCRIPT}" ]; then
          sudo install -m 0755 -o root -g root "${CRON_BIN_SRC}/${CRON_SCRIPT}" "${CRON_BIN_DST}/${CRON_SCRIPT}"
          echo "  >> installed : ${CRON_BIN_DST}/${CRON_SCRIPT}"
        else
          echo "Please check a file : ${CRON_BIN_SRC}/${CRON_SCRIPT}"
        fi
      done
      echo

      # >>>> Legacy executables — only this project's own old name is removed here.
      #      symfony-scripts-logs.sh was registered in the user's crontab by an early version but never installed.
      # The shared names in /usr/local/bin (sw-*.sh) belong to ~/.claude: deleting them here would break the host-wide
      # jobs or another repository that has not redeployed yet. ~/.claude removes the retired ones once no cron entry
      # references them.
      sudo rm -f "/usr/local/bin/${CRON_PROJECT}-logs.sh"
      echo

      # ----------------------------------------------------------------------------------------------------------------
      # Cron - Legacy root jobs (/etc/cron.d/symfony-scripts)
      # ----------------------------------------------------------------------------------------------------------------
      # Earlier versions ran sw-symfony-var-logs.sh and sw-ubuntu-var-logs.sh as root from this file. The first now runs
      # from the user's crontab below; the second is a host-wide job in ~/.claude's /etc/cron.d/claude-common. Remove
      # the old file only once the common one exists, so the root jobs never disappear whatever the deployment order.
      # (/etc/cron.d is mode 700, so even the existence test needs sudo.)
      if sudo test -f "/etc/cron.d/${CRON_PROJECT}"; then
        if sudo test -f /etc/cron.d/claude-common; then
          sudo rm -f "/etc/cron.d/${CRON_PROJECT}"
          echo "  >> removed : /etc/cron.d/${CRON_PROJECT} (root jobs belong to /etc/cron.d/claude-common)"
        else
          echo "  >> [WARN] kept : /etc/cron.d/${CRON_PROJECT} — /etc/cron.d/claude-common is missing. Deploy ~/.claude, then re-run this deployment."
        fi
        echo
      fi

      # ----------------------------------------------------------------------------------------------------------------
      # Cron - Configure Files (user crontab)
      # ----------------------------------------------------------------------------------------------------------------

      TARGET_USER="${USER}"

      CRON_TMP=$(mktemp "/tmp/${CRON_PROJECT}-cron.XXXXXX")

      # No `trap`: this file is sourced, so an EXIT trap would stay armed for the rest of deploy.sh, and `setExit`
      # ends with SIGKILL, which no trap survives. The temporary file is removed explicitly below.

      # Section boundaries. Removal and insertion must see the same strings, so they are defined once. Markers must
      # differ per repository (rule 1).
      CRON_MARKER_BEGIN="# >>>> BEGIN ${CRON_PROJECT} cron"
      CRON_MARKER_END="# >>>> END ${CRON_PROJECT} cron"

      # 1. Current crontab into a temporary file
      sudo -u "${TARGET_USER}" crontab -l 2>/dev/null > "${CRON_TMP}"

      # 2-a. Drop this project's section as a whole — comments and environment lines go with the jobs.
      sed -i "\\|^${CRON_MARKER_BEGIN}$|,\\|^${CRON_MARKER_END}$|d" "${CRON_TMP}"

      # 2-b. Legacy entries from before the section existed — OUTSIDE every managed section only (rule 1).
      #      Fixed-string matching (no regex escaping); the list travels through ENVIRON because `awk -v` interprets
      #      backslashes.
      CRON_LEGACY_JOBS="${CRON_PROJECT}-logs.sh sw-symfony-var-logs.sh ubuntu-var-logs.sh" \
      awk '
        BEGIN { nj = split(ENVIRON["CRON_LEGACY_JOBS"], jobs, " ") }
        /^# >>>> BEGIN .+ cron$/ { inside = 1 }
        inside { print; if ($0 ~ /^# >>>> END .+ cron$/) inside = 0; next }
        {
          for (i = 1; i <= nj; i++) if (index($0, jobs[i]) > 0) next
          print
        }
      ' "${CRON_TMP}" > "${CRON_TMP}.tidy"
      mv "${CRON_TMP}.tidy" "${CRON_TMP}"

      # 2-c. Normalise blank lines — no leading or trailing blanks, runs collapsed to one. The trailing ones must go,
      #      or the separator added below shifts by a line on every run and the result is no longer idempotent.
      awk 'NF { if (pending && emitted) print ""; pending = 0; emitted = 1; print; next } emitted { pending = 1 }' \
        "${CRON_TMP}" > "${CRON_TMP}.tidy"
      mv "${CRON_TMP}.tidy" "${CRON_TMP}"

      if [ -s "${CRON_TMP}" ]; then
        echo "" >> "${CRON_TMP}"
      fi

      # 3. New section — always between the markers, so 2-a removes it on the next run.
      #
      # - `MAILTO=""` + `logger`: cron mails output by default and this host has no MTA, so failures vanished.
      # - `2>&1 >/dev/null`: the script logs every line itself, so forwarding stdout would write each line twice.
      # - `flock -n` with a project-named lock (rule 3); `PATH` because cron's default omits /usr/local/bin.
      # - The tag is `<project>-<job>`, the same as the script's LOG_TAG — several checkouts run this job.
      # - Paths are expanded now — cron does not expand `$` inside variable assignments. The variables are redefined
      #   in every section, so values from an earlier section do not leak into these jobs.
      {
        echo "${CRON_MARKER_BEGIN}"
        echo "# >>>> Managed by ${CRON_PROJECT}'s scripts/deploy/dev/windows/wsl/environment/_crontab.sh."
        echo "# >>>> Edits here vanish on the next deployment — change the script. Host-wide jobs live in the claude-common section (~/.claude)."
        echo "SHELL=/bin/bash"
        echo "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
        echo "MAILTO=\"\""
        echo "SYMFONY_LOG_DIR=${PROJECT_PATH}/app/var/log"
        echo ""
        echo "# >>>> Symfony runtime logs — truncated only above the threshold (200 MiB)"
        echo "*/15 * * * * /usr/bin/flock -n /tmp/${CRON_PROJECT}-sw-symfony-var-logs.lock ${CRON_BIN_DST}/sw-symfony-var-logs.sh 2>&1 >/dev/null | /usr/bin/logger -t ${CRON_PROJECT}-sw-symfony-var-logs"
        echo "${CRON_MARKER_END}"
      } >> "${CRON_TMP}"

      # 4. Apply
      sudo -u "${TARGET_USER}" crontab "${CRON_TMP}"

      rm -f "${CRON_TMP}"

      # ----------------------------------------------------------------------------------------------------------------
      # Cron - List
      # ----------------------------------------------------------------------------------------------------------------

      echo ">>>> Linux - Cron - User (${TARGET_USER}) — ${CRON_PROJECT} section"
      echo
      sudo -u "${TARGET_USER}" crontab -l 2>/dev/null | sed -n "\\|^${CRON_MARKER_BEGIN}$|,\\|^${CRON_MARKER_END}$|p"
      echo

      # >>>> Sourced module: unset its globals — setEnd on the normal path does not know them.
      unset CRON_PROJECT CRON_BIN_SRC CRON_BIN_DST CRON_USER_SCRIPTS CRON_SCRIPT CRON_TMP TARGET_USER
      unset CRON_MARKER_BEGIN CRON_MARKER_END

    fi
else
  echo "Please check Operating System"
  setExit
fi
