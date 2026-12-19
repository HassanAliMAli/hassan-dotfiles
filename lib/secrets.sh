# shellcheck shell=bash
# lib/secrets.sh — keep every key file inside the repo, behind a symlink.
#
# Key values live in <repo>/secrets/<name>.key, which is gitignored. The path
# every script, manifest and agent config already uses, ~/.config/secrets, is
# kept working by a relative symlink per file. That way the repo is the only
# place a key exists, while `cat ~/.config/secrets/openrouter.key` and
# `{file:~/.config/secrets/openrouter.key}` behave exactly as before.
#
# Public interface:
#   secrets_sync DEST_DIR    move live key files into DEST_DIR and link them back
#   secrets_ensure DEST_DIR MANIFEST
#                            create an empty placeholder for every expected key
#                            so the file layout is complete without any value
#   check_secrets MANIFEST   warn about expected keys that are missing or empty

# _secrets_link_back SRC_DIR DEST_DIR NAME
#
# Point SRC_DIR/NAME at DEST_DIR/NAME with a relative symlink. A correct link
# is left alone; a wrong or dangling one is replaced.
_secrets_link_back() {
  local src_dir="$1" dest_dir="$2" name="$3" link="$1/$3" rel resolved want
  if [ -L "$link" ]; then
    resolved="$(realpath -- "$link" 2>/dev/null || true)"
    want="$(realpath -- "$dest_dir/$name" 2>/dev/null || true)"
    if [ -n "$resolved" ] && [ "$resolved" = "$want" ]; then
      log_ok "ok $link"
      return 0
    fi
  fi
  if ! rel="$(realpath -m --relative-to="$src_dir" "$dest_dir/$name")"; then
    log_err "cannot compute relative path for $link"
    return 1
  fi
  run ln -sfn -- "$rel" "$link" || return 1
  log_info "link $link -> $rel"
}

# secrets_sync DEST_DIR
#
# For every regular file in ~/.config/secrets that is not a managed helper
# script: move it into DEST_DIR (unless an identical copy is already there),
# keep DEST_DIR private (700) and the file private (600), then symlink the
# home path back. Files that exist in both places with different content are
# never overwritten: the home file stays and a warning says so.
secrets_sync() {
  local dest="${1:-}"
  local src="$HOME/.config/secrets" entry name target
  local moved=0 linked=0 kept=0 conflicts=0

  [ -n "$dest" ] || { log_err "secrets_sync: usage: secrets_sync DEST_DIR"; return 1; }

  if [ "$DRY_RUN" = 1 ]; then
    run mkdir -p -m 700 -- "$dest"
    run mkdir -p -m 700 -- "$src"
    run chmod 700 -- "$src"
  else
    mkdir -p -m 700 -- "$dest" || { log_err "cannot create $dest"; return 1; }
    mkdir -p -m 700 -- "$src" || { log_err "cannot create $src"; return 1; }
    chmod 700 -- "$dest" "$src" || { log_err "cannot chmod secrets directories"; return 1; }
  fi

  for entry in "$src"/* "$src"/.[!.]*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    name="$(basename -- "$entry")"
    target="$dest/$name"

    # Helper scripts are code, not secrets: they are tracked under
    # configs/secrets/ and linked by manifest/links.tsv.
    case "$name" in
      *-helper.sh) continue ;;
    esac

    if [ -L "$entry" ]; then
      if [ ! -e "$entry" ] && [ -f "$target" ]; then
        # Dangling link from a moved checkout: repoint it at the repo copy.
        _secrets_link_back "$src" "$dest" "$name" || return 1
        linked=$((linked + 1))
      fi
      continue
    fi

    if [ "$DRY_RUN" = 1 ]; then
      if [ -e "$target" ]; then
        printf '+ remove %s (identical copy already in %s) and link it back\n' \
          "$entry" "$target"
        kept=$((kept + 1))
      else
        printf '+ move %s -> %s and link it back\n' "$entry" "$target"
        moved=$((moved + 1))
      fi
      continue
    fi

    if [ -e "$target" ]; then
      if cmp -s -- "$entry" "$target"; then
        run rm -f -- "$entry" || return 1
        kept=$((kept + 1))
      else
        log_warn "both $entry and $target exist with different content; left as is"
        conflicts=$((conflicts + 1))
        continue
      fi
    else
      run mv -- "$entry" "$target" || return 1
      moved=$((moved + 1))
    fi
    run chmod 600 -- "$target" || return 1
    _secrets_link_back "$src" "$dest" "$name" || return 1
    linked=$((linked + 1))
  done

  if [ "$DRY_RUN" = 1 ]; then
    log_info "secrets: would move $moved key file(s) into $dest, link them, and keep $kept already there"
    return 0
  fi
  log_info "secrets: $moved moved, $kept already in the repo, $linked linked"
  if [ "$conflicts" -gt 0 ]; then
    log_warn "secrets: $conflicts file(s) differ between ~/.config/secrets and $dest; resolve them by hand"
  fi
  return 0
}

# secrets_ensure DEST_DIR MANIFEST
#
# A fresh clone has no key files at all, and a user who never reads the README
# runs bootstrap straight away. Create an empty, mode-600 placeholder in
# DEST_DIR for every key listed in MANIFEST, so every consumer finds its file,
# the symlink farm is complete, and nothing has to guess. An empty file means
# "not configured yet"; no script treats it as a value. The LiteLLM master key
# is excluded: install-litellm-proxy generates that one itself.
secrets_ensure() {
  local dest="${1:-}" manifest="${2:-}" src="$HOME/.config/secrets" path name target link
  local created=0 present=0
  [ -n "$dest" ] && [ -n "$manifest" ] \
    || { log_err "secrets_ensure: usage: secrets_ensure DEST_DIR MANIFEST"; return 1; }
  [ -f "$manifest" ] || { log_err "secrets manifest missing: $manifest"; return 1; }

  if [ "$DRY_RUN" = 1 ]; then
    run mkdir -p -m 700 -- "$dest"
  else
    mkdir -p -m 700 -- "$dest" || { log_err "cannot create $dest"; return 1; }
    chmod 700 -- "$dest" || { log_err "cannot chmod $dest"; return 1; }
  fi

  while IFS=$'\t' read -r path _ || [ -n "$path" ]; do
    case "$path" in ''|'#'*) continue;; '~/'*) : ;; *) log_err "invalid secret path: $path"; return 1;; esac
    name="$(basename -- "$path")"
    case "$name" in
      litellm.key) continue ;;  # generated by scripts/install-litellm-proxy
    esac
    target="$dest/$name"
    if [ -e "$target" ]; then
      present=$((present + 1))
    else
      if [ "$DRY_RUN" = 1 ]; then
        printf '+ create empty %s (placeholder; add the key to enable it)\n' "$target"
      else
        run install -m 600 /dev/null "$target" || return 1
      fi
      created=$((created + 1))
    fi
    # Point the home path at the repo copy. A real (non-symlink) file in the
    # home directory is never replaced here: secrets_sync left it alone because
    # its content differs from the repo copy, and that decision stands.
    link="$src/$name"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
      continue
    fi
    if [ "$DRY_RUN" = 1 ] && [ ! -e "$target" ]; then
      printf '+ link %s -> %s (after creating it)\n' "$link" "$target"
    else
      _secrets_link_back "$src" "$dest" "$name" || return 1
    fi
  done < "$manifest"

  if [ "$DRY_RUN" = 1 ]; then
    log_info "secrets: would create $created placeholder file(s) in $dest, $present already there"
    return 0
  fi
  if [ "$created" -gt 0 ]; then
    log_info "secrets: created $created empty placeholder file(s) in $dest; add keys to enable them"
  fi
  return 0
}

check_secrets() {
  local manifest="$1" path description
  SECRETS_MISSING=0
  [ -f "$manifest" ] || { log_err "secrets manifest missing: $manifest"; return 1; }
  run mkdir -p -m 700 -- "$HOME/.config/secrets" || return 1
  run chmod 700 -- "$HOME/.config/secrets" || return 1
  while IFS=$'\t' read -r path description || [ -n "$path" ]; do
    case "$path" in ''|'#'*) continue;; '~/'*) path="$HOME/${path#\~/}";; *) log_err "invalid secret path"; return 1;; esac
    if [ ! -s "$path" ] || [ ! -r "$path" ]; then
      log_warn "missing or empty key: $path ($description)"
      SECRETS_MISSING=$((SECRETS_MISSING + 1))
    fi
  done < "$manifest"
}
