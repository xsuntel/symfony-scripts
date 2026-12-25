#!/bin/bash

set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Deploy - Dev - Linux - Ubuntu - Process - App
# ----------------------------------------------------------------------------------------------------------------------
# Truncates Symfony runtime logs once they cross a size threshold.
#
# `set -euo pipefail` is deliberately ACTIVE here — this is a standalone utility run from cron, not a
# sourced module. @see ~/.claude/output-styles/utility-shell-script-style.md — its section on the shebang and strict mode
#
# **No sudo, not root.** The target files are owned by the developer running the checkout, so the job runs from
# that user's crontab. Until 2026-12-16 this file was a template: environment/_crontab.sh substituted the checkout
# path for a placeholder, installed it to /usr/local/bin and ran it as root from /etc/cron.d/symfony-scripts with
# `sudo tee`, truncating every hour unconditionally. That copy also shared /usr/local/bin with the other repositories'
# newer, environment-driven script of the same name, so whichever repository deployed last decided what every
# repository's job ran. Root-owned logs (/var/log, supervisor) are a host-wide job owned by ~/.claude
# (/etc/cron.d/claude-common), not by this repository.
#
# Installed to /usr/local/libexec/symfony-scripts/ and run from cron, so the repository layout is not
# discoverable here. Override SYMFONY_LOG_DIR in the crontab entry when the checkout lives elsewhere.
# ----------------------------------------------------------------------------------------------------------------------

LOG_DIR="${SYMFONY_LOG_DIR:-${HOME}/GitHub/symfony-scripts/app/var/log}"

# Truncate only above this size. An unconditional truncate destroys the log a developer is actively
# reading; the point of this job is to stop unbounded growth, not to keep the file empty.
MAX_BYTES="${SYMFONY_LOG_MAX_BYTES:-209715200}"   # 200 MiB

# Project-prefixed: every Symfony checkout runs the same job, so the job name alone does not say which.
LOG_TAG="symfony-scripts-sw-symfony-var-logs"

LOG_FILES=(
    "dev.log"
    "prod.log"
    "xdebug.log"
)

DRY_RUN="no"
if [ "${1:-}" == "--dry-run" ]; then
    DRY_RUN="yes"
fi

log_message() {
    local LEVEL="$1"
    local MESSAGE="$2"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [${LEVEL}] ${MESSAGE}"
    logger -t "${LOG_TAG}" "[${LEVEL}] ${MESSAGE}" 2>/dev/null || true
}

if [ ! -d "${LOG_DIR}" ]; then
    log_message "ERROR" "Log directory not found: ${LOG_DIR}"
    exit 1
fi

log_message "INFO" "Scanning ${LOG_DIR} (threshold: ${MAX_BYTES} bytes, dry-run: ${DRY_RUN})"

for FILE in "${LOG_FILES[@]}"; do
    TARGET="${LOG_DIR}/${FILE}"

    if [ ! -f "${TARGET}" ]; then
        log_message "INFO" "Skipped (not found): ${TARGET}"
        continue
    fi

    SIZE=$(stat -c '%s' "${TARGET}")

    if [ "${SIZE}" -lt "${MAX_BYTES}" ]; then
        log_message "INFO" "Skipped (below threshold, ${SIZE} bytes): ${TARGET}"
        continue
    fi

    if [ "${DRY_RUN}" == "yes" ]; then
        log_message "INFO" "[dry-run] Would truncate (${SIZE} bytes): ${TARGET}"
        continue
    fi

    # Truncate in place rather than delete+recreate — Monolog holds the handle open, so unlinking the
    # file would send every later write to an unlinked inode until the process restarts.
    : > "${TARGET}"
    log_message "INFO" "Truncated (was ${SIZE} bytes): ${TARGET}"
done

exit 0
