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
#   link_apply_tree SRC_ABS TGT_ABS link one directory (backup + relative symlink)
#   link_apply_tree_manifest FILE   apply a `source<TAB>target` TSV of directories
#   link_remove SRC_ABS TARGET_ABS  remove a link this repo made (backup kept)
#   link_remove_manifest MANIFEST   remove the file links of a manifest
#   link_remove_tree_manifest FILE  remove the directory links of a manifest
#
# After either manifest call, LINK_OK and LINK_FAILED hold the row counts.
# link_apply_manifest links files only; directories need link_apply_tree_manifest
# so a stray directory in links.tsv can never replace a real one.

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
#
# link_apply_tree SRC_ABS TARGET_ABS does the same for a directory source. A
# real directory target is backed up (renamed, keeping its contents) rather than
# merged, so the repo copy becomes the single source of truth.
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

# link_apply_tree SRC_ABS TARGET_ABS
#
# Directory counterpart of link_apply. Used for trees that must stay a single
# directory (a skill, a script bundle). A real directory target is renamed to a
# timestamped backup instead of being merged, so nothing is silently lost and
# the repo copy wins.
link_apply_tree() {
  local src="${1:-}"
  local target="${2:-}"
  local src_resolved target_resolved rel backup

  if [ -z "$src" ] || [ -z "$target" ]; then
    log_err "link_apply_tree: usage: link_apply_tree SRC_ABS TARGET_ABS"
    return 1
  fi

  if [ ! -d "$src" ]; then
    log_err "source is not a directory: $src"
    return 1
  fi
  if ! src_resolved="$(realpath -- "$src")"; then
    log_err "cannot resolve source: $src"
    return 1
  fi

  if [ -L "$target" ]; then
    target_resolved="$(realpath -- "$target" 2>/dev/null || true)"
    if [ -n "$target_resolved" ] && [ "$target_resolved" = "$src_resolved" ]; then
      log_ok "ok $target"
      return 0
    fi
  fi

  if [ -e "$target" ] && [ ! -L "$target" ] && [ ! -d "$target" ]; then
    log_err "refusing to link over a regular file: $target"
    return 1
  fi

  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ "${NO_BACKUP:-0}" = "1" ]; then
      log_info "removing existing $target (--no-backup)"
      run rm -rf -- "$target" || return 1
    else
      # Keep backups out of the target's own directory when the caller says so.
      # A skill backup sitting inside ~/.agents/skills would itself be discovered
      # as a skill, so step_links points LINK_TREE_BACKUP elsewhere.
      if [ -n "${LINK_TREE_BACKUP:-}" ]; then
        backup="$LINK_TREE_BACKUP/$(basename -- "$target").bak.$(date +%Y%m%d-%H%M%S)"
        run mkdir -p -- "$LINK_TREE_BACKUP" || return 1
      else
        backup="$target.bak.$(date +%Y%m%d-%H%M%S)"
      fi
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

# link_remove SRC_ABS TARGET_ABS
#
# Undo link_apply for one row: remove the symlink only when it still points at
# SRC. A real file, or a symlink someone re-pointed elsewhere, is left alone and
# reported. Backups link_apply made (TARGET.bak.*) are never deleted here; the
# log names the newest one instead of moving it back, because an old config can
# be stale and the user should choose.
#
# Missing target: reported as ok (nothing to remove). Returns 1 only when the
# target could not be removed.
link_remove() {
  local src="${1:-}"
  local target="${2:-}"
  local src_resolved target_resolved backup restored

  if [ -z "$src" ] || [ -z "$target" ]; then
    log_err "link_remove: usage: link_remove SRC_ABS TARGET_ABS"
    return 1
  fi
  src_resolved="$(realpath -m -- "$src" 2>/dev/null || true)"

  if [ ! -L "$target" ] && [ ! -e "$target" ]; then
    log_ok "absent $target"
    return 0
  fi
  if [ ! -L "$target" ]; then
    log_warn "not a symlink, left alone: $target"
    return 0
  fi
  target_resolved="$(realpath -m -- "$target" 2>/dev/null || true)"
  if [ -z "$target_resolved" ] || [ "$target_resolved" != "$src_resolved" ]; then
    log_warn "symlink does not point at this repo, left alone: $target -> $(readlink -- "$target")"
    return 0
  fi
  run rm -f -- "$target" || return 1
  log_ok "removed $target"

  # Restore the newest backup of this exact target, if link_apply made one.
  restored=""
  for backup in "$target".bak.*; do
    [ -e "$backup" ] || [ -L "$backup" ] || continue
    restored="$backup"
  done
  if [ -n "$restored" ]; then
    log_info "your previous file is still at $restored (not moved back)"
  fi
  return 0
}

# link_remove_tree SRC_ABS TARGET_ABS
#
# Directory counterpart of link_remove, for the skill links in
# manifest/skill-links.tsv. Only a symlink that resolves to SRC is removed; a
# real directory is never deleted from here (a skill folder someone kept by
# hand is not ours to remove).
link_remove_tree() {
  local src="${1:-}"
  local target="${2:-}"
  local src_resolved target_resolved backup restored

  if [ -z "$src" ] || [ -z "$target" ]; then
    log_err "link_remove_tree: usage: link_remove_tree SRC_ABS TARGET_ABS"
    return 1
  fi
  src_resolved="$(realpath -m -- "$src" 2>/dev/null || true)"

  if [ ! -L "$target" ] && [ ! -e "$target" ]; then
    log_ok "absent $target"
    return 0
  fi
  if [ ! -L "$target" ]; then
    log_warn "not a symlink, left alone: $target"
    return 0
  fi
  target_resolved="$(realpath -m -- "$target" 2>/dev/null || true)"
  if [ -z "$target_resolved" ] || [ "$target_resolved" != "$src_resolved" ]; then
    log_warn "symlink does not point at this repo, left alone: $target -> $(readlink -- "$target")"
    return 0
  fi
  run rm -f -- "$target" || return 1
  log_ok "removed $target"

  restored=""
  for backup in "$target".bak.*; do
    [ -e "$backup" ] || [ -L "$backup" ] || continue
    restored="$backup"
  done
  if [ -n "$restored" ]; then
    log_info "your previous folder is still at $restored (not moved back)"
  fi
  return 0
}

# _link_read_manifest MANIFEST APPLY_FN
#
# Shared TSV walk for the file and directory manifests. Rows are
# `source<TAB>target`; blank lines and `#` comments are skipped. One bad row
# never stops the rest, and the return status is 1 if any row failed.
#
# LINK_ONLY (comma list of expanded targets or target prefixes) restricts the
# walk to matching rows, so the graphical installer can apply one group (say
# ~/.local/bin) without touching the rest. An empty LINK_ONLY applies every row.
_link_wanted() {
  local tgt="${1:-}" entry
  [ -n "${LINK_ONLY:-}" ] || return 0
  local IFS=','
  for entry in $LINK_ONLY; do
    entry="${entry#"${entry%%[![:space:]]*}"}"
    entry="${entry%"${entry##*[![:space:]]}"}"
    [ -n "$entry" ] || continue
    case "$entry" in
      '~') entry="$HOME" ;;
      '~/'*) entry="$HOME/${entry#\~/}" ;;
    esac
    case "$tgt" in
      "$entry" | "$entry"/*) return 0 ;;
    esac
  done
  return 1
}

_link_read_manifest() {
  local manifest="${1:-}"
  local fn="${2:-}"
  local src tgt src_abs verb="linked"
  local ok=0 failed=0

  case "$fn" in
    link_remove | link_remove_tree) verb="removed" ;;
  esac

  LINK_OK=0
  LINK_FAILED=0

  if [ -z "$manifest" ] || [ -z "$fn" ]; then
    log_err "_link_read_manifest: usage: _link_read_manifest MANIFEST APPLY_FN"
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

    if ! _link_wanted "$tgt"; then
      continue
    fi

    if "$fn" "$src_abs" "$tgt"; then
      ok=$((ok + 1))
    else
      failed=$((failed + 1))
    fi
  done <"$manifest"

  LINK_OK="$ok"
  LINK_FAILED="$failed"

  if [ "$failed" -gt 0 ]; then
    log_warn "links: $ok $verb, $failed failed"
    return 1
  fi
  log_info "links: $ok $verb, 0 failed"
  return 0
}

# link_apply_tree_manifest MANIFEST
#
# Same TSV format as link_apply_manifest, for directory sources. Kept separate
# so neither manifest can quietly start replacing the other kind of target.
link_apply_tree_manifest() {
  _link_read_manifest "${1:-}" link_apply_tree
}

# link_apply_manifest MANIFEST
#
# TSV rows are `source<TAB>target`: source is repo-relative, target is
# home-relative (`~` expands to $HOME). Blank lines and `#` comments are
# skipped. One bad row never stops the rest; returns 1 if any row failed.
link_apply_manifest() {
  _link_read_manifest "${1:-}" link_apply
}

# link_remove_manifest MANIFEST / link_remove_tree_manifest FILE
#
# The removal counterparts: same TSV walk, same LINK_ONLY filter (so the
# graphical installer removes exactly the group the user ticked), but the
# function only removes symlinks this repo made.
link_remove_manifest() {
  _link_read_manifest "${1:-}" link_remove
}

link_remove_tree_manifest() {
  _link_read_manifest "${1:-}" link_remove_tree
}
