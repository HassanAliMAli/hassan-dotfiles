# shellcheck shell=bash
# lib/log.sh — logging helpers and the dry-run-aware `run` wrapper.
#
# Sourced by bootstrap.sh (and by the other lib/*.sh consumers). This file
# deliberately does NOT enable `set -e`; the caller owns shell options.

# Colors only when stdout is a terminal; plain text otherwise (pipes, logs).
if [ -t 1 ]; then
  _LOG_C_RESET=$'\033[0m'
  _LOG_C_INFO=$'\033[36m'
  _LOG_C_OK=$'\033[32m'
  _LOG_C_WARN=$'\033[33m'
  _LOG_C_ERR=$'\033[31m'
else
  _LOG_C_RESET=''
  _LOG_C_INFO=''
  _LOG_C_OK=''
  _LOG_C_WARN=''
  _LOG_C_ERR=''
fi

log_info() { printf '%s[info]%s %s\n' "$_LOG_C_INFO" "$_LOG_C_RESET" "$*"; }
log_ok()   { printf '%s[ ok ]%s %s\n' "$_LOG_C_OK"   "$_LOG_C_RESET" "$*"; }
log_warn() { printf '%s[warn]%s %s\n' "$_LOG_C_WARN" "$_LOG_C_RESET" "$*" >&2; }
log_err()  { printf '%s[err ]%s %s\n' "$_LOG_C_ERR"  "$_LOG_C_RESET" "$*" >&2; }

# die MSG — log an error to stderr and exit 1.
die() {
  log_err "$*"
  exit 1
}

# run CMD... — print the command, then either stop (dry-run) or execute it.
# In dry-run mode nothing runs and the exit status is 0; otherwise the exit
# status of CMD is propagated to the caller.
run() {
  printf '+ %s\n' "$*"
  if [ "${DRY_RUN:-0}" = "1" ]; then
    return 0
  fi
  "$@"
}
