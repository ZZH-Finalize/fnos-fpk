#!/bin/bash
# pynode-check: directly invoke the "python" and "node" commands and append
# the results (resolved path, output, exit code) to a log file.
#
# Usage: check.sh [phase]   (phase defaults to $TRIM_APP_STATUS or "runtime")

PHASE="${1:-${TRIM_APP_STATUS:-runtime}}"

# fnOS passes no PATH; set a sane default, then prepend every installed
# runtime's bin dir (python312 / nodejs_v22 live under /var/apps/*/target/bin)
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
for d in /var/apps/*/target/bin; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

LOG_FILE="${TRIM_PKGVAR:-/tmp}/pynode-check.log"

log() {
    echo "$1" >> "$LOG_FILE"
}

# Run one command directly and log the outcome.
check_cmd() {
    local name="$1"
    local resolved rc out
    resolved="$(command -v "$name" 2>/dev/null)"
    log "--------------------------------------------------------------"
    log "[$(date '+%Y-%m-%d %H:%M:%S')] phase=${PHASE} cmd=${name}"
    log "  resolved : ${resolved:-<not found on PATH>}"
    if [ -n "$resolved" ]; then
        out="$("$name" --version 2>&1)"
        rc=$?
        log "  output   : ${out}"
        log "  exit code: ${rc}"
        if [ $rc -eq 0 ]; then
            log "  verdict  : OK - '${name}' is usable"
        else
            log "  verdict  : FAIL - '${name}' exited with code ${rc}"
        fi
    else
        log "  output   : <command not executed>"
        log "  exit code: 127"
        log "  verdict  : FAIL - '${name}' not found on PATH"
        # hint: the python312 runtime ships python3, not necessarily python
        if [ "$name" = "python" ]; then
            local p3
            p3="$(command -v python3 2>/dev/null)"
            log "  hint     : python3 resolves to ${p3:-<not found>}"
        fi
    fi
}

log "=============================================================="
log "pynode-check run: phase=${PHASE} app=${TRIM_APPNAME:-?} ver=${TRIM_APPVER:-?}"
log "  PATH     : ${PATH}"
check_cmd python
check_cmd node
log "=============================================================="

# Keep a copy in the first data-share path so it is easy to retrieve
if [ -n "${TRIM_DATA_SHARE_PATHS:-}" ]; then
    share="${TRIM_DATA_SHARE_PATHS%%:*}"
    if [ -d "$share" ] && [ -w "$share" ]; then
        cp -f "$LOG_FILE" "$share/pynode-check.log" 2>/dev/null
    fi
fi

# Diagnostic tool: always exit 0 so install/start is not blocked;
# the verdict lives in the log.
exit 0