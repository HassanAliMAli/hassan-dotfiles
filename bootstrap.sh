#!/usr/bin/env bash
# bootstrap.sh — entrypoint for hassan-dotfiles.
#
# Derives the repo root from its own location, parses the full flag set, sources
# the libraries under lib/, and runs the bootstrap steps.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_ROOT

# --- Defaults -----------------------------------------------------------------
DRY_RUN=0        # 1 => print actions, change nothing
ASSUME_YES=0     # 1 => skip interactive confirmations
NO_BACKUP=0      # 1 => remove existing files instead of backing them up
UPDATE=1         # 1 => update outdated tools (default), 0 => install missing only
ONLY=''          # comma-separated package allow-list
SKIP=''          # comma-separated package deny-list
RUN_PACKAGES=0   # subset: run only the packages step
RUN_LINKS=0      # subset: run only the links step
RUN_PROVIDERS=0  # subset: run only the providers step
RUN_MCP=0        # subset: run only the MCP registration step
RUN_SERVICES=0   # subset: run only the user-service step
RUN_ORACLE=0     # subset: run only the Oracle VM config step
RUN_SKILLS=0     # subset: run only the skills fetch step
RUN_SECRETS=0    # subset: run only the secrets migration step
RUN_ALL=1        # default: every step, including providers
PULL=0           # 1 => fast-forward this checkout to origin before anything else
NO_PULL=0        # 1 => never try to update the checkout

# --- Libraries ----------------------------------------------------------------
for _lib in "$REPO_ROOT"/lib/*.sh; do
  # shellcheck source=/dev/null
  . "$_lib"
done
unset _lib

# --- Usage --------------------------------------------------------------------
usage() {
  cat <<'EOF'
hassan-dotfiles — declarative machine configuration bootstrap

Usage: bootstrap.sh [OPTIONS]

With no options, runs every step, including provider commands and saved selections.

Options:
  --dry-run        Print actions without changing anything
  --yes            Assume yes; skip interactive confirmations
  --no-backup      Do not back up existing files; remove them instead
  --update         Update outdated tools (default)
  --no-update      Do not update; install only tools that are missing
  --only LIST      Only process these packages (comma-separated)
  --skip LIST      Skip these packages (comma-separated)
  --packages       Run only the packages step
  --links          Run only the links step
  --providers      Run only the providers step
  --mcp            Run only the MCP registration step (Claude servers, all + key-gated)
  --services       Run only the LiteLLM proxy user-service step
  --skills         Run only the agent-skills fetch step
  --secrets        Run only the key-file migration step
  --oracle         Write the Oracle VM config and check reachability
  --pull           Fast-forward this checkout from origin before running
  --no-pull        Never try to update this checkout
  --all            Run every step (default)
  -h, --help       Show this help and exit
EOF
}

# --- Argument parsing ---------------------------------------------------------
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)    DRY_RUN=1 ;;
    --yes)        ASSUME_YES=1 ;;
    --no-backup)  NO_BACKUP=1 ;;
    --update)     UPDATE=1 ;;
    --no-update)  UPDATE=0 ;;
    --only)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      ONLY="$2"; shift ;;
    --only=*)     ONLY="${1#--only=}" ;;
    --skip)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      SKIP="$2"; shift ;;
    --skip=*)     SKIP="${1#--skip=}" ;;
    --packages)   RUN_PACKAGES=1; RUN_ALL=0 ;;
    --links)      RUN_LINKS=1; RUN_ALL=0 ;;
    --providers)  RUN_PROVIDERS=1; RUN_ALL=0 ;;
    --mcp)        RUN_MCP=1; RUN_ALL=0 ;;
    --services)   RUN_SERVICES=1; RUN_ALL=0 ;;
    --skills)     RUN_SKILLS=1; RUN_ALL=0 ;;
    --secrets)    RUN_SECRETS=1; RUN_ALL=0 ;;
    --oracle)     RUN_ORACLE=1; RUN_ALL=0 ;;
    --pull)       PULL=1 ;;
    --no-pull)    NO_PULL=1 ;;
    --all)        RUN_ALL=1 ;;
    -h|--help)    usage; exit 0 ;;
    *)
      log_err "unknown flag: $1"
      usage >&2
      exit 2 ;;
  esac
  shift
done

# --- Steps --------------------------------------------------------------------
step_os() {
  if [ -r /etc/os-release ]; then
    local ID VERSION_ID
    . /etc/os-release
    if [ "${ID:-}" != ubuntu ] || [ "${VERSION_ID:-}" != 26.04 ]; then
      log_warn "Designed for Ubuntu 26.04; detected ${ID:-unknown} ${VERSION_ID:-unknown}"
    fi
  else
    log_warn "Cannot detect operating system"
  fi
}

step_npm_prefix() {
  # The packages step runs `npm install -g`, which writes to npm's prefix. The
  # default prefix is /usr, so without this an unprivileged run fails. Link the
  # tracked .npmrc before packages; the links step later sees it is correct and
  # reports "ok" instead of replacing it.
  local src="$REPO_ROOT/configs/shells/npmrc"
  if [ ! -f "$src" ]; then
    log_err "missing $src; npm install -g would need sudo"
    return 1
  fi
  link_apply "$src" "$HOME/.npmrc" || return 1
  # Make the prefix reachable in this session too: the agent CLIs installed
  # below are called later in this same run (the MCP registration step).
  case ":$PATH:" in
    *":$HOME/.npm-global/bin:"*) ;;
    *) PATH="$HOME/.npm-global/bin:$PATH" ;;
  esac
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
  esac
  export PATH
}

step_packages() {
  local manifest="$REPO_ROOT/manifest/packages.tsv"
  if [ ! -f "$manifest" ]; then
    log_err "no packages manifest at $manifest"
    return 1
  fi
  # Prime sudo once so a long run does not stop at the first apt row.
  pkg_sudo_prepare "$manifest"
  # A failed package must not abort the whole bootstrap; report it and let the
  # summary surface the failure. The engine sets PKG_INSTALLED/PKG_UPDATED/
  # PKG_SKIPPED/PKG_FAILED.
  if ! pkg_apply_manifest "$manifest"; then
    log_warn "some packages failed; see messages above"
    return 1
  fi
}

step_pull() {
  # The repo is the install source, so the first thing a run should do is bring
  # it to the latest main. Only a fast-forward is ever done: a dirty checkout,
  # local commits or a detached worktree is left alone and reported, never
  # merged, reset or force-pushed.
  local branch remote
  command -v git >/dev/null 2>&1 || { log_warn "git is not installed; skipping update"; return 0; }
  git -C "$REPO_ROOT" rev-parse --git-dir >/dev/null 2>&1 || return 0
  branch="$(git -C "$REPO_ROOT" symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
  if [ -z "$branch" ]; then
    log_warn "checkout is not on a branch; skipping update"
    return 0
  fi
  remote="$(git -C "$REPO_ROOT" remote get-url origin 2>/dev/null || true)"
  [ -n "$remote" ] || { log_info "no origin remote; skipping update"; return 0; }
  # Only a branch that is published upstream can be updated; a local feature
  # branch or a worktree branch has nothing to fast-forward to.
  git -C "$REPO_ROOT" rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null \
    || { log_info "$branch is not published on origin; skipping update"; return 0; }
  if [ -n "$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null)" ]; then
    log_warn "working tree has local changes; skipping update (commit or stash them first)"
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    printf '+ git -C %s pull --ff-only\n' "$REPO_ROOT"
    return 0
  fi
  if ! git -C "$REPO_ROOT" fetch --quiet origin "$branch" 2>/dev/null; then
    log_warn "cannot fetch origin/$branch from $remote; continuing with the current checkout"
    return 0
  fi
  if git -C "$REPO_ROOT" merge --ff-only --quiet "origin/$branch"; then
    log_ok "checkout updated to origin/$branch ($(git -C "$REPO_ROOT" rev-parse --short HEAD))"
  else
    log_warn "origin/$branch cannot be fast-forwarded; continuing with the current checkout"
  fi
  return 0
}

step_skills() {
  # Third-party skill files are not committed. They are fetched from their
  # upstream repositories here, before the link step, so a fresh machine and an
  # existing one both end up with the latest copies.
  local script="$REPO_ROOT/scripts/install-skills"
  if [ ! -x "$script" ]; then
    log_err "missing executable: $script"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    python3 -I "$script" --dry-run
  else
    python3 -I "$script"
  fi
}

step_secrets() {
  # Keys live in <repo>/secrets, gitignored; ~/.config/secrets keeps working
  # through a relative symlink per file. This moves anything still only in the
  # home directory into the repo on the first run. A dry run only reports: a
  # preview must never move a key out of ~/.config/secrets.
  if [ "$DRY_RUN" = 1 ]; then
    secrets_sync "$REPO_ROOT/secrets" || return 1
    secrets_ensure "$REPO_ROOT/secrets" "$REPO_ROOT/manifest/secrets.tsv" || return 1
    return 0
  fi
  secrets_sync "$REPO_ROOT/secrets" || return 1
  secrets_ensure "$REPO_ROOT/secrets" "$REPO_ROOT/manifest/secrets.tsv" || return 1
  check_secrets "$REPO_ROOT/manifest/secrets.tsv"
}

step_shims() {
  local name target failed=0
  while IFS=$'\t' read -r name target || [ -n "$name" ]; do
    case "$name" in ''|'#'*) continue;; esac
    case "$name" in *[!a-zA-Z0-9_.-]*|.|..) log_err "invalid shim name: $name"; failed=1; continue;; esac
    case "$target" in '~/'*) target="$HOME/${target#\~/}";; *) log_err "invalid shim target: $target"; failed=1; continue;; esac
    # A moved repo leaves stale shims pointing at the old path. Say so instead of
    # silently skipping the row: an unresolved shim on PATH fails at runtime, and
    # a caller like Claude's apiKeyHelper would break with no obvious cause.
    if [ ! -f "$target" ]; then
      if [ -L "$HOME/.local/bin/$name" ] && [ ! -e "$HOME/.local/bin/$name" ]; then
        log_warn "shim $name points at a missing target: $HOME/.local/bin/$name"
        failed=1
      else
        log_warn "shim target missing: $target"
      fi
      continue
    fi
    link_apply "$target" "$HOME/.local/bin/$name" || failed=1
  done < "$REPO_ROOT/manifest/shims.tsv"
  return "$failed"
}

step_links() {
  local manifest="$REPO_ROOT/manifest/links.tsv"
  local skills_manifest="$REPO_ROOT/manifest/skill-links.tsv"
  local failed=0 files_ok files_failed

  if [ ! -f "$manifest" ]; then
    log_err "no links manifest at $manifest"
    return 1
  fi
  # A failed link must not abort the whole bootstrap; report it and let the
  # summary surface the failure. The engine sets LINK_OK/LINK_FAILED, which are
  # summed here because skills are linked through a separate directory manifest.
  if ! link_apply_manifest "$manifest"; then
    log_warn "some file links failed; see messages above"
    failed=1
  fi
  files_ok="${LINK_OK:-0}"
  files_failed="${LINK_FAILED:-0}"
  LINK_OK=0
  LINK_FAILED=0

  if [ ! -f "$skills_manifest" ]; then
    log_warn "no skills manifest yet; run bootstrap.sh --skills to fetch and link them"
  else
    # Back up replaced skill directories outside ~/.agents/skills: a directory
    # left beside the skill would be discovered as a second skill of that name.
    LINK_TREE_BACKUP="$HOME/.local/share/hdf/backups/skills"
    if ! link_apply_tree_manifest "$skills_manifest"; then
      log_warn "some skill links failed; see messages above"
      failed=1
    fi
    unset LINK_TREE_BACKUP
  fi

  LINK_OK=$((files_ok + LINK_OK))
  LINK_FAILED=$((files_failed + LINK_FAILED))

  return "$failed"
}

step_mcp() {
  # Three registrations, all idempotent: the always-on servers every machine
  # needs, the key-gated ones that only exist once their key file does, and the
  # Claude plugins the tracked settings.json already enables.
  local script="$REPO_ROOT/scripts/install-claude-mcp"
  local optional="$REPO_ROOT/scripts/install-mcp-optional"
  local plugins="$REPO_ROOT/scripts/install-claude-plugins"
  local failed=0
  if [ ! -x "$script" ]; then
    log_err "missing executable: $script"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$script" --dry-run || failed=1
  else
    "$script" || failed=1
  fi
  if [ ! -x "$optional" ]; then
    log_err "missing executable: $optional"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$optional" --dry-run || failed=1
  else
    "$optional" || failed=1
  fi
  if [ ! -x "$plugins" ]; then
    log_err "missing executable: $plugins"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$plugins" --dry-run || failed=1
  else
    "$plugins" || failed=1
  fi
  return "$failed"
}

step_render() {
  # Codex is rendered, not linked: seed a missing live config from the tracked
  # source. An existing live file is never touched unless --force is passed.
  if [ "$DRY_RUN" = 1 ]; then
    python3 "$REPO_ROOT/scripts/render-codex" --dry-run
  else
    python3 "$REPO_ROOT/scripts/render-codex"
  fi
}

step_providers() {
  # sync/attach only write generated files and provider definitions; a failure
  # there is a real error. `apply` activates saved selections and refuses when a
  # selected provider's key file is empty — on a fresh machine that is expected,
  # so it is a warning, not a failed bootstrap.
  if [ "$DRY_RUN" = 1 ]; then
    python3 "$REPO_ROOT/scripts/providers" sync --dry-run || return 1
    python3 "$REPO_ROOT/scripts/providers" attach --dry-run || return 1
    if ! python3 "$REPO_ROOT/scripts/providers" apply --dry-run; then
      log_warn "saved provider selections not applied (a selected key is empty); add it and re-run"
    fi
    return 0
  fi
  python3 "$REPO_ROOT/scripts/providers" sync --apply || return 1
  python3 "$REPO_ROOT/scripts/providers" attach || return 1
  if ! python3 "$REPO_ROOT/scripts/providers" apply; then
    log_warn "saved provider selections not applied (a selected key is empty); add it and re-run"
  fi
  return 0
}

step_services() {
  local script="$REPO_ROOT/scripts/install-litellm-proxy"
  if [ ! -x "$script" ]; then
    log_err "missing executable: $script"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$script" --dry-run
  else
    "$script"
  fi
}

step_oracle() {
  # The VM is optional on a fresh laptop: an unreachable host must never fail
  # the bootstrap, so this step only writes the config and reports.
  local conf="$HOME/.config/hdf/oracle.conf"

  if [ -f "$conf" ]; then
    log_info "$conf exists, leaving it unchanged"
  elif [ "$DRY_RUN" = 1 ]; then
    printf '+ write %s\n' "$conf"
    return 0
  else
    run mkdir -p "$(dirname "$conf")" || return 1
    # A failed write must not be reported as "wrote": the file is the only
    # thing standing between the user and "no oracle config".
    if ! cat >"$conf" <<'EOF'
# Oracle VM connection details, read by `oracle` (scripts/oracle).
# ORACLE_HOST is the tailnet MagicDNS name; the fallback is the public IP used
# when DNS or the tailnet is unavailable.
ORACLE_HOST=hassan-cloud-system
ORACLE_USER=ubuntu
ORACLE_IDENTITY=$HOME/Desktop/private-key.key
ORACLE_FALLBACK_IP=140.245.37.253
ORACLE_TIMEOUT=15
ORACLE_SETTLE=25
EOF
    then
      log_err "could not write $conf"
      return 1
    fi
    chmod 600 "$conf" || { log_err "could not chmod $conf"; return 1; }
    log_ok "wrote $conf"
  fi

  # Dry-run does not probe (no connection is needed to prove the config path
  # works), but it does print the drift table: that is the one thing a dry-run
  # is for here. provision reads the VM itself and is guarded by `|| true`, so
  # an unreachable VM degrades to a warning like every other path below.
  if [ "$DRY_RUN" = 1 ]; then
    "$REPO_ROOT/scripts/oracle" provision --dry-run || true
    return 0
  fi

  # The reachability probe reads the same config `oracle` does, so the two
  # cannot disagree about which host is being described.
  local host='' user='' identity='' fallback=''
  # shellcheck source=/dev/null
  . "$conf" 2>/dev/null || true
  host="${ORACLE_HOST:-}"
  user="${ORACLE_USER:-ubuntu}"
  identity="${ORACLE_IDENTITY:-$HOME/Desktop/private-key.key}"
  fallback="${ORACLE_FALLBACK_IP:-}"

  if [ ! -r "$identity" ]; then
    log_warn "no SSH key at $identity; oracle will not connect until you place one"
    return 0
  fi

  local candidate reached=0
  for candidate in $host $fallback; do
    [ -n "$candidate" ] || continue
    if timeout 25 ssh -i "$identity" -o BatchMode=yes -o ConnectTimeout=10 \
      "$user@$candidate" true 2>/dev/null; then
      log_ok "Oracle VM reachable at $candidate"
      reached=1
      break
    fi
    log_warn "cannot reach $candidate"
  done

  if [ "$reached" = 0 ]; then
    log_warn "Oracle VM not reachable now; oracle will retry on each run"
    return 0
  fi

  # The VM is up, so make its config match this repo. A difference here is
  # reported, never fatal: the VM runs fine with old units, and failing the
  # bootstrap over a stale unit would block every unrelated dotfile step.
  if [ "$DRY_RUN" = 1 ]; then
    "$REPO_ROOT/scripts/oracle" provision --dry-run || true
  else
    if ! "$REPO_ROOT/scripts/oracle" provision --yes; then
      log_warn "vm config not fully applied; run: oracle provision"
    fi
  fi

  return 0
}

step_summary() {  log_info "summary: ${PKG_INSTALLED:-0} installed, ${PKG_UPDATED:-0} updated, ${PKG_FAILED:-0} package failures; ${LINK_OK:-0} links ok, ${LINK_FAILED:-0} link failures; ${SECRETS_MISSING:-0} missing keys"
}

# --- Main ---------------------------------------------------------------------
main() {
  local failed=0
  if [ "$RUN_ALL" = 1 ] && [ "$NO_PULL" = 0 ]; then
    PULL=1
  fi
  if [ "$PULL" = 1 ] && [ "$NO_PULL" = 0 ]; then
    step_pull || failed=1
  fi
  if [ "$RUN_ALL" = 1 ]; then
    step_os
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_PACKAGES" = 1 ]; then
    step_npm_prefix || failed=1
    step_packages || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_SECRETS" = 1 ]; then
    step_secrets || failed=1
  fi
  # Shims are part of linking: `--links` alone must be enough to expose the
  # MCP binaries on a fresh machine. Links run first because a shim target can
  # itself be a linked repo file (apex-brain-mcp under ~/.config/hdf), and a
  # shim created before its target exists would point at nothing.
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_SKILLS" = 1 ]; then
    # Fetch before linking: links resolve into configs/agents/skills, and a
    # fresh clone has none of those directories yet. A bare `--links` does not
    # fetch, so provider sync stays offline; it links what is already there.
    step_skills || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_LINKS" = 1 ]; then
    step_links || failed=1
    step_shims || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_MCP" = 1 ]; then
    step_mcp || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_PROVIDERS" = 1 ]; then
    step_render || failed=1
    step_providers || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_SERVICES" = 1 ]; then
    step_services || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_ORACLE" = 1 ]; then
    step_oracle || failed=1
  fi
  step_summary
  return "$failed"
}

main "$@"
