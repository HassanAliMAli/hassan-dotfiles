# shellcheck shell=bash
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
