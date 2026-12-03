# shellcheck shell=bash
# lib/link.sh — per-file symlink engine with backups.
#
# Creates RELATIVE symlinks from a live path (usually under $HOME) to a file in
# this repo, backing up whatever was there first. Sourced by bootstrap.sh and
# safe to source directly from a test shell: it derives REPO_ROOT from its own
# location when bootstrap.sh has not set it. Like the other libraries it does
# NOT enable `set -e`; the caller owns shell options.
#
# Public interface:
#   link_apply SRC_ABS TARGET_ABS   link one file (backup + relative symlink)
#   link_apply_manifest MANIFEST    apply a `source<TAB>target` TSV
#
# After link_apply_manifest, LINK_OK and LINK_FAILED hold the row counts.

if [ -z "${REPO_ROOT:-}" ]; then
  REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi

# Row counters; link_apply_manifest refreshes them, and they stay safe to read
# (for the eventual summary) even when no manifest has been processed.
LINK_OK="${LINK_OK:-0}"
LINK_FAILED="${LINK_FAILED:-0}"

# link_apply SRC_ABS TARGET_ABS
#
# Order of operations:
#   1. source must exist;
#   2. an existing correct symlink is a no-op;
#   3. a real directory target is refused (this project links files only);
#   4. an existing file or symlink (including dangling) is backed up, or
#      removed when NO_BACKUP=1;
#   5. the target's parent directory is created;
#   6. a relative symlink is created/replaced.
link_apply() {
  local src="${1:-}"
  local target="${2:-}"
  local src_resolved target_resolved rel backup

  if [ -z "$src" ] || [ -z "$target" ]; then
    log_err "link_apply: usage: link_apply SRC_ABS TARGET_ABS"
    return 1
  fi

  if [ ! -f "$src" ]; then
    log_err "source is not a regular file: $src"
    return 1
  fi
  if ! src_resolved="$(realpath -- "$src")"; then
    log_err "cannot resolve source: $src"
    return 1
  fi

  # Already the desired link? Compare resolved paths so a correct relative link
  # is recognized no matter how it is spelled.
  if [ -L "$target" ]; then
    target_resolved="$(realpath -- "$target" 2>/dev/null || true)"
    if [ -n "$target_resolved" ] && [ "$target_resolved" = "$src_resolved" ]; then
      log_ok "ok $target"
      return 0
    fi
  fi

  # Directories are never replaced: only per-file links are supported.
  if [ -d "$target" ] && [ ! -L "$target" ]; then
    log_err "refusing to link over a directory: $target"
    return 1
  fi

  # Back up (or remove) an existing real file or any symlink, dangling included.
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ "${NO_BACKUP:-0}" = "1" ]; then
      log_info "removing existing $target (--no-backup)"
      run rm -f -- "$target" || return 1
    else
      backup="$target.bak.$(date +%Y%m%d-%H%M%S)"
      while [ -e "$backup" ] || [ -L "$backup" ]; do backup="${backup}.1"; done
      log_info "backing up $target -> $backup"
      run mv -- "$target" "$backup" || return 1
    fi
  fi

  run mkdir -p -- "$(dirname "$target")" || return 1

  if ! rel="$(realpath -m --relative-to="$(dirname "$target")" "$src_resolved")"; then
    log_err "cannot compute relative path from $(dirname "$target") to $src_resolved"
    return 1
  fi

  log_info "link $target -> $rel"
  run ln -sfn -- "$rel" "$target" || return 1
  return 0
}

# link_apply_manifest MANIFEST
#
# TSV rows are `source<TAB>target`: source is repo-relative, target is
# home-relative (`~` expands to $HOME). Blank lines and `#` comments are
# skipped. One bad row never stops the rest; returns 1 if any row failed.
link_apply_manifest() {
  local manifest="${1:-}"
  local src tgt src_abs tgt_abs
  local ok=0 failed=0

  LINK_OK=0
  LINK_FAILED=0

  if [ -z "$manifest" ]; then
    log_err "link_apply_manifest: usage: link_apply_manifest MANIFEST_PATH"
    return 1
  fi
  if [ ! -f "$manifest" ]; then
    log_err "links manifest not found: $manifest"
    return 1
  fi

  while IFS=$'\t' read -r src tgt || [ -n "$src" ]; do
    src="${src%$'\r'}"
    tgt="${tgt%$'\r'}"

    case "$src" in
      '' | '#'*) continue ;;
    esac

    if [ -z "$tgt" ]; then
      log_err "$manifest: missing target for source: $src"
      failed=$((failed + 1))
      continue
    fi

    case "$tgt" in
      '~') tgt="$HOME" ;;
      '~/'*) tgt="$HOME/${tgt#\~/}" ;;
      '~'*)
        log_err "$manifest: unsupported target (only ~ and ~/ expand): $tgt"
        failed=$((failed + 1))
        continue
        ;;
    esac
    case "$tgt" in
      /*) ;;
      *) tgt="$HOME/$tgt" ;;
    esac

    case "$src" in
      /*) src_abs="$src" ;;
      *) src_abs="$REPO_ROOT/$src" ;;
    esac

    if link_apply "$src_abs" "$tgt"; then
      ok=$((ok + 1))
    else
      failed=$((failed + 1))
    fi
  done <"$manifest"

  LINK_OK="$ok"
  LINK_FAILED="$failed"

  if [ "$failed" -gt 0 ]; then
    log_warn "links: $ok linked, $failed failed"
    return 1
  fi
  log_info "links: $ok linked, 0 failed"
  return 0
}
