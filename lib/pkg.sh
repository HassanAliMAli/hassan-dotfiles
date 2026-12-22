# shellcheck shell=bash
# lib/pkg.sh — package install / update / skip engine.
#
# Reads a `packages.tsv` manifest whose columns are:
#   name <TAB> check <TAB> install <TAB> update <TAB> kind <TAB> stale
# where `-` means "empty". `kind` is one of `apt`, `npm-global`, `custom`.
#
# Sourced by bootstrap.sh and safe to source directly from a test shell: it
# derives REPO_ROOT from its own location when bootstrap.sh has not set it.
# Like the other libraries it does NOT enable `set -e`; the caller owns shell
# options.
#
# Public interface:
#   pkg_installed CHECK_CMD                                 -> 0 installed / 1 not
#   pkg_stale KIND NAME UPDATE_CMD STALE_CMD                -> 0 stale / 1 current
#   pkg_apply_manifest MANIFEST_PATH                        -> 0 / 1 if any failed
#
# After pkg_apply_manifest, PKG_INSTALLED, PKG_UPDATED, PKG_SKIPPED and
# PKG_FAILED hold the row counts.

if [ -z "${REPO_ROOT:-}" ]; then
  REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi

# Row counters; pkg_apply_manifest refreshes them, and they stay safe to read
# (for the eventual summary) even when no manifest has been processed.
PKG_INSTALLED="${PKG_INSTALLED:-0}"
PKG_UPDATED="${PKG_UPDATED:-0}"
PKG_SKIPPED="${PKG_SKIPPED:-0}"
PKG_FAILED="${PKG_FAILED:-0}"

# pkg_installed CHECK_CMD
#
# Runs CHECK_CMD through `bash -c` with a 60s timeout (when `timeout` is
# available) and reports its exit status: 0 means the tool is present. An
# empty or `-` check can never be satisfied, so it reports "not installed".
pkg_installed() {
  local check="${1:-}"
  case "$check" in '' | '-') return 1 ;; esac

  if command -v timeout >/dev/null 2>&1; then
    timeout 60 bash -c "$check" >/dev/null 2>&1
  else
    bash -c "$check" >/dev/null 2>&1
  fi
}

# _pkg_in_list LIST NAME
#
# True (0) when NAME is one of the comma-separated, whitespace-trimmed entries
# in LIST. An empty LIST never matches.
_pkg_in_list() {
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

# _pkg_npm_name NAME UPDATE_CMD
#
# Echoes the npm package spec an npm-global row refers to. The manifest's name
# column is the command name (e.g. `claude`), which is not always the npm
# package (`@anthropic-ai/claude-code`), so prefer the token that follows
# `-g`/`--global` in the install/update command and fall back to NAME.
_pkg_npm_name() {
  local name="$1" cmd="${2:-}" spec
  spec="$(printf '%s\n' "$cmd" | awk '{for (i=1;i<=NF;i++) if ($i=="-g" || $i=="--global") {print $(i+1); exit}}')"
  [ -n "$spec" ] || spec="$name"
  # Drop a trailing `@version`; keep the leading `@` of scoped names.
  if [[ "$spec" == *@* && "${spec##*@}" != */* ]]; then
    spec="${spec%@*}"
  fi
  printf '%s\n' "$spec"
}

# _pkg_npm_stale NAME UPDATE_CMD
#
# Stale when the globally installed version differs from the latest published
# version. Unknown on either side reports "not stale" so we never update blind.
_pkg_npm_stale() {
  local spec latest installed line
  command -v npm >/dev/null 2>&1 || return 1

  spec="$(_pkg_npm_name "$1" "${2:-}")"

  latest="$(npm view "$spec" version 2>/dev/null | tr -d '[:space:]' || true)"
  line="$(npm ls -g --depth=0 "$spec" 2>/dev/null | grep -F -- "$spec@" | head -n1 || true)"
  installed="${line##*"$spec"@}"
  installed="${installed%%[[:space:]]*}"

  [ -n "$installed" ] && [ -n "$latest" ] || return 1
  [ "$installed" != "$latest" ]
}

# pkg_stale KIND NAME UPDATE_CMD STALE_CMD
#
# Reports whether the named package is outdated:
#   apt        — a non-upgraded package is pending (`apt-get -s install`).
#   npm-global — installed version differs from the published version.
#   custom     — runs STALE_CMD when present; a `-` never auto-updates.
pkg_stale() {
  local kind="${1:-custom}" name="${2:-}" upd="${3:-}" stale="${4:-}"

  case "$kind" in
    apt)
      command -v apt-get >/dev/null 2>&1 || return 1
      # `|| true` keeps a nonzero apt-get from poisoning the pipeline under
      # `set -o pipefail`; grep's status is what we care about.
      { apt-get -s install "$name" 2>/dev/null || true; } | grep -q '^Inst '
      ;;
    npm-global)
      _pkg_npm_stale "$name" "$upd"
      ;;
    custom | '')
      case "$stale" in '' | '-') return 1 ;; esac
      bash -c "$stale" >/dev/null 2>&1
      ;;
    *)
      log_warn "pkg_stale: unknown kind '$kind' for $name; treating as up to date"
      return 1
      ;;
  esac
}

# _pkg_is_system_upgrade CMD
#
# True (0) when CMD would trigger a system-wide apt upgrade (`apt-get upgrade`,
# `apt full-upgrade`, ...). Such commands must never be run: updates are scoped
# to the tools this repo manages via `apt-get install --only-upgrade`.
_pkg_is_system_upgrade() {
  local cmd="${1:-}" word seen_apt=0
  # shellcheck disable=SC2086  # inspect the command word by word
  for word in $cmd; do
    case "$word" in
      apt | apt-get | aptitude)
        seen_apt=1 ;;
      upgrade | dist-upgrade | full-upgrade)
        [ "$seen_apt" = 1 ] && return 0 ;;
      -*) : ;;
      *)
        # The first non-option token after the apt binary is the subcommand;
        # anything other than an upgrade subcommand is fine.
        [ "$seen_apt" = 1 ] && return 1 ;;
    esac
  done
  return 1
}

# pkg_confirm PROMPT
#
# Interactive gate for installs/updates. Auto-accepts with --yes (ASSUME_YES=1)
# and in dry-run (nothing is changed, so there is nothing to confirm).
pkg_confirm() {
  local prompt="${1:-continue?}" reply
  [ "${ASSUME_YES:-0}" = "1" ] && return 0
  [ "${DRY_RUN:-0}" = "1" ] && return 0
  printf '%s [y/N] ' "$prompt" >&2
  read -r reply || return 1
  case "$reply" in
    [yY] | [yY][eE][sS]) return 0 ;;
    *) return 1 ;;
  esac
}

# pkg_sudo_prepare MANIFEST_PATH
#
# Some rows are `sudo apt-get ...`. Asking for the password once, up front,
# keeps a long run from stopping at the first apt row (or failing every row when
# there is no terminal, e.g. launched from a menu). Never fatal: when sudo
# cannot be primed the run continues and each apt row reports its own failure.
pkg_sudo_prepare() {
  local manifest="${1:-}"
  [ -f "$manifest" ] || return 0
  grep -q 'sudo ' "$manifest" || return 0
  # A cached timestamp answers `sudo -n true`. The sudoers drop-in written by
  # scripts/install-sudoers allows only manifest commands, so probe its
  # harmless `install -d /etc/apt/keyrings` rule too: passwordless apt rows
  # then need no priming at all.
  if sudo -n true 2>/dev/null || sudo -n install -d -m 755 /etc/apt/keyrings 2>/dev/null; then
    return 0
  fi
  if [ "${DRY_RUN:-0}" = "1" ]; then
    printf '+ sudo -v (asks once; apt rows need it)\n'
    return 0
  fi
  # `sudo -v` reads the password from the terminal, not from this script's
  # stdin, so a piped run still prompts on the tty when one is attached.
  if [ -t 0 ] || [ -r /dev/tty ]; then
    log_info "sudo is needed for apt packages; asking once"
    if sudo -v; then
      return 0
    fi
    log_warn "sudo was not granted; apt rows will fail, everything else continues"
    return 0
  fi
  # sudo-rs only reads SUDO_ASKPASS with -A, so a caller without a terminal
  # (the graphical installer) exports SUDO_ASKPASS for this priming call. The
  # timestamp it creates is what the plain `sudo` rows below reuse.
  if [ -n "${SUDO_ASKPASS:-}" ] && [ -x "${SUDO_ASKPASS}" ]; then
    log_info "sudo is needed for apt packages; asking once through the askpass helper"
    if sudo -A -v; then
      return 0
    fi
    log_warn "sudo was not granted; apt rows will fail, everything else continues"
    return 0
  fi
  log_warn "sudo needs a password and no terminal is attached; run 'sudo -v' first if apt rows must install"
  return 0
}

# pkg_apply_manifest MANIFEST_PATH
#
# Processes every packages.tsv row, honoring ONLY/SKIP (comma lists) and an
# interactive confirm when ASSUME_YES=0. A failing row is counted and the loop
# continues; returns 1 when any row failed.
pkg_apply_manifest() {
  local manifest="${1:-}"
  local name check install upd kind stale
  local installed=0 updated=0 skipped=0 failed=0

  PKG_INSTALLED=0
  PKG_UPDATED=0
  PKG_SKIPPED=0
  PKG_FAILED=0

  if [ -z "$manifest" ]; then
    log_err "pkg_apply_manifest: usage: pkg_apply_manifest MANIFEST_PATH"
    return 1
  fi
  if [ ! -f "$manifest" ]; then
    log_err "packages manifest not found: $manifest"
    return 1
  fi

  # Read the manifest on fd 3 so the loop body keeps the real stdin: the
  # interactive confirm reads the user's answer, not the next manifest line.
  while IFS=$'\t' read -r name check install upd kind stale <&3 || [ -n "$name" ]; do
    name="${name%$'\r'}"
    check="${check%$'\r'}"
    install="${install%$'\r'}"
    upd="${upd%$'\r'}"
    kind="${kind%$'\r'}"
    stale="${stale%$'\r'}"

    case "$name" in '' | '#'*) continue ;; esac

    # ONLY allow-list: anything not named is filtered out entirely.
    if [ -n "${ONLY:-}" ] && ! _pkg_in_list "$ONLY" "$name"; then
      log_info "skip $name (not in --only)"
      skipped=$((skipped + 1))
      continue
    fi
    # SKIP deny-list: anything named is filtered out entirely.
    if _pkg_in_list "${SKIP:-}" "$name"; then
      log_info "skip $name (--skip)"
      skipped=$((skipped + 1))
      continue
    fi

    # --- Missing: install ---------------------------------------------------
    if ! pkg_installed "$check"; then
      if [ -z "$install" ] || [ "$install" = '-' ]; then
        log_err "$name: missing but no install command is defined"
        failed=$((failed + 1))
        continue
      fi
      if _pkg_is_system_upgrade "$install"; then
        log_err "$name: refusing system-wide upgrade command: $install"
        failed=$((failed + 1))
        continue
      fi
      if ! pkg_confirm "install $name?"; then
        log_warn "$name: install declined"
        skipped=$((skipped + 1))
        continue
      fi
      log_info "install $name"
      # Manifest commands are shell snippets: installers commonly need pipes
      # and `&&`, so run them through bash rather than word-splitting.
      if run bash -c "$install"; then
        installed=$((installed + 1))
      else
        log_err "$name: install failed"
        failed=$((failed + 1))
      fi
      continue
    fi

    # --- Present: maybe update ---------------------------------------------
    if [ "${UPDATE:-1}" = "1" ] && [ -n "$upd" ] && [ "$upd" != '-' ] \
       && pkg_stale "${kind:-custom}" "$name" "$upd" "$stale"; then
      if _pkg_is_system_upgrade "$upd"; then
        log_err "$name: refusing system-wide upgrade command: $upd"
        failed=$((failed + 1))
        continue
      fi
      if ! pkg_confirm "update $name?"; then
        log_warn "$name: update declined"
        skipped=$((skipped + 1))
        continue
      fi
      log_info "update $name"
      if run bash -c "$upd"; then
        updated=$((updated + 1))
      else
        log_err "$name: update failed"
        failed=$((failed + 1))
      fi
      continue
    fi

    # --- Present and current (or updates disabled): nothing to do -----------
    log_ok "ok $name"
    skipped=$((skipped + 1))
  done 3<"$manifest"

  PKG_INSTALLED="$installed"
  PKG_UPDATED="$updated"
  PKG_SKIPPED="$skipped"
  PKG_FAILED="$failed"

  if [ "$failed" -gt 0 ]; then
    log_warn "packages: $installed installed, $updated updated, $skipped skipped, $failed failed"
    return 1
  fi
  log_info "packages: $installed installed, $updated updated, $skipped skipped, 0 failed"
  return 0
}
