# shellcheck shell=bash
# lib/remove.sh — package removal engine (the uninstall half of lib/pkg.sh).
#
# Reads a `remove.tsv` manifest whose columns are:
#   name <TAB> kind <TAB> remove <TAB> note
# where `-` in the remove column means "nothing to remove" (an OS package the
# repo never installed, for example). `kind` is informational (apt,
# npm-global, pipx, custom); the remove command is authoritative and runs
# through `bash -c`, exactly like the install column of packages.tsv, so a row
# can chain `npm uninstall ...; rm -f ...` the same way an installer chains
# `curl ... && apt-get install ...`.
#
# The removal commands live in a manifest instead of being derived from the
# install commands: an apt row installs `nushell` only after adding a keyring
# and a list file, and `docker` installs the `docker.io` package, so the apt
# package name is not always the row name. An explicit recipe is the only
# version that can be read and audited.
#
# Sourced by bin/hdf-install-run and safe to source from a test shell. Like the
# other libraries it does NOT enable `set -e`; the caller owns shell options.
#
# Public interface:
#   remove_apply_manifest MANIFEST  -> 0 / 1 if any row failed
#   remove_sudo_prepare MANIFEST [ONLY]
#
# After remove_apply_manifest, REMOVE_DONE, REMOVE_SKIPPED and REMOVE_FAILED
# hold the row counts. ONLY/SKIP are comma lists, as in lib/pkg.sh.
#
# There is no confirmation here on purpose: the caller (the graphical installer,
# the terminal menu) asks once with the full list before calling, and a bare CLI
# run is already explicit in its flags. --dry-run prints every recipe.

if [ -z "${REPO_ROOT:-}" ]; then
  REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi

# Row counters; remove_apply_manifest refreshes them, and they stay safe to read
# (for the summary) even when no manifest has been processed.
REMOVE_DONE="${REMOVE_DONE:-0}"
REMOVE_SKIPPED="${REMOVE_SKIPPED:-0}"
REMOVE_FAILED="${REMOVE_FAILED:-0}"

# _remove_in_list LIST NAME
#
# True (0) when NAME is one of the comma-separated, whitespace-trimmed entries
# in LIST. An empty LIST never matches.
_remove_in_list() {
  local list="${1:-}" name="${2:-}" item
  [ -n "$list" ] || return 1
  local IFS=','
  # shellcheck disable=SC2086  # deliberate split on the comma IFS above
  for item in $list; do
    item="${item#"${item%%[![:space:]]*}"}"
    item="${item%"${item##*[![:space:]]}"}"
    [ "$item" = "$name" ] && return 0
  done
  return 1
}

# _remove_run CMD
#
# Print the recipe, then run it through bash (dry-run aware). A recipe's exit
# status is its last command, so a row can put a best-effort step first and the
# real removal last.
_remove_run() {
  local cmd="${1:-}"
  printf '+ %s\n' "$cmd"
  if [ "${DRY_RUN:-0}" = "1" ]; then
    return 0
  fi
  bash -c "$cmd"
}

# remove_sudo_prepare MANIFEST [ONLY]
#
# Ask for the sudo password once when a selected row needs root. Unlike
# pkg_sudo_prepare this does NOT accept the sudoers drop-in as proof: that file
# grants the manifest's `apt-get install` commands only, and `apt-get remove`
# still needs a password. A cached sudo timestamp is fine to reuse.
remove_sudo_prepare() {
  local manifest="${1:-}" only="${2:-}"
  local name kind cmd note needs=0
  [ -f "$manifest" ] || return 0

  while IFS=$'\t' read -r name kind cmd note || [ -n "$name" ]; do
    name="${name%$'\r'}"
    cmd="${cmd%$'\r'}"
    case "$name" in '' | '#'*) continue ;; esac
    if [ -n "$only" ] && ! _remove_in_list "$only" "$name"; then
      continue
    fi
    case "$cmd" in *'sudo '*) needs=1 ;; esac
  done <"$manifest"
  [ "$needs" = 1 ] || return 0

  if sudo -n true 2>/dev/null; then
    return 0
  fi
  if [ "${DRY_RUN:-0}" = "1" ]; then
    printf '+ sudo -v (asks once; apt removals need it)\n'
    return 0
  fi
  if [ -t 0 ] || [ -r /dev/tty ]; then
    log_info "sudo is needed to remove apt packages; asking once"
    if sudo -v; then
      return 0
    fi
    log_warn "sudo was not granted; apt rows will fail, everything else continues"
    return 0
  fi
  if [ -n "${SUDO_ASKPASS:-}" ] && [ -x "${SUDO_ASKPASS}" ]; then
    log_info "sudo is needed to remove apt packages; asking once through the askpass helper"
    if sudo -A -v; then
      return 0
    fi
    log_warn "sudo was not granted; apt rows will fail, everything else continues"
    return 0
  fi
  log_warn "sudo needs a password and no terminal is attached; run 'sudo -v' first if apt rows must be removed"
  return 0
}

# remove_apply_manifest MANIFEST
#
# Processes every remove.tsv row, honouring ONLY/SKIP (comma lists). Rows run in
# REVERSE manifest order: dependents first (npm tools before nodejs, pipx apps
# before pipx, uv tools before uv). A failing row is counted and the loop
# continues; returns 1 when any row failed. Rows with `-` are reported as
# skipped, never as done: "nothing to remove" is the honest outcome for a
# package this repo deliberately keeps.
remove_apply_manifest() {
  local manifest="${1:-}"
  local name kind cmd note
  local done=0 skipped=0 failed=0
  local -a lines=()

  REMOVE_DONE=0
  REMOVE_SKIPPED=0
  REMOVE_FAILED=0

  if [ -z "$manifest" ]; then
    log_err "remove_apply_manifest: usage: remove_apply_manifest MANIFEST"
    return 1
  fi
  if [ ! -f "$manifest" ]; then
    log_err "remove manifest not found: $manifest"
    return 1
  fi

  # Read on fd 3 so a recipe that reads stdin cannot eat the manifest. All rows
  # are collected first so they can be walked backwards.
  while IFS= read -r line <&3 || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in '' | '#'*) continue ;; esac
    lines+=("$line")
  done 3<"$manifest"

  local i
  for ((i = ${#lines[@]} - 1; i >= 0; i--)); do
    IFS=$'\t' read -r name kind cmd note <<<"${lines[$i]}"
    [ "$note" = '-' ] && note=""

    if [ -n "${ONLY:-}" ] && ! _remove_in_list "$ONLY" "$name"; then
      skipped=$((skipped + 1))
      continue
    fi
    if _remove_in_list "${SKIP:-}" "$name"; then
      log_info "skip $name (--skip)"
      skipped=$((skipped + 1))
      continue
    fi

    if [ -z "$cmd" ] || [ "$cmd" = '-' ]; then
      log_info "$name: nothing to remove${note:+ ($note)}"
      skipped=$((skipped + 1))
      continue
    fi

    log_info "remove $name (${kind:-custom})${note:+ — $note}"
    if _remove_run "$cmd"; then
      done=$((done + 1))
      log_ok "$name removed"
    else
      log_err "$name: removal failed"
      failed=$((failed + 1))
    fi
  done

  REMOVE_DONE="$done"
  REMOVE_SKIPPED="$skipped"
  REMOVE_FAILED="$failed"

  if [ "$failed" -gt 0 ]; then
    log_warn "removals: $done removed, $skipped skipped, $failed failed"
    return 1
  fi
  log_info "removals: $done removed, $skipped skipped, 0 failed"
  return 0
}
