#!/usr/bin/env bash
# bootstrap.sh — entrypoint for hassan-dotfiles.
#
# Derives the repo root from its own location, sources the libraries under lib/,
# asks what to run, and runs the chosen bootstrap steps. There are no flags:
# the menu (or HDF_STEPS for scripts inside this repo) is the only interface.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_ROOT

# --- Defaults -----------------------------------------------------------------
DRY_RUN=0        # 1 => print actions, change nothing
ASSUME_YES=0     # 1 => skip interactive confirmations
NO_BACKUP=0      # 1 => remove existing files instead of backing them up
UPDATE=1         # 1 => update outdated tools, 0 => install missing only
ONLY=''          # comma-separated package allow-list
SKIP=''          # comma-separated package deny-list
LINK_ONLY=''     # comma-separated link target allow-list (links step only)
RUN_PACKAGES=0   # subset: run only the packages step
RUN_LINKS=0      # subset: run only the links step
RUN_PROVIDERS=0  # subset: run only the providers step
RUN_MCP=0        # subset: run only the MCP registration step
RUN_SERVICES=0   # subset: run only the user-service step
RUN_ORACLE=0     # subset: run only the Oracle VM config step
RUN_SKILLS=0     # subset: run only the skills fetch step
RUN_SECRETS=0    # subset: run only the secrets migration step
RUN_STACK=0      # subset: run only the self-hosted SEO stack step
RUN_ALL=0        # set by the menu, or by HDF_STEPS=all
PULL=0           # 1 => fast-forward this checkout to origin before anything else
NO_PULL=0        # 1 => never try to update the checkout
STEPS_CHOSEN=0   # 1 => the menu (or HDF_STEPS) already picked the steps

# Every choice made by the menu can also be passed through the environment, so
# scripts inside this repo can request one step without a command-line flag.
# HDF_STEPS is a comma list: all, packages, links, skills, mcp, providers,
# services, stack, oracle, secrets, preview. HDF_DRY_RUN=1 previews, HDF_YES=1 skips
# confirmations, HDF_UPDATE=0 installs missing tools only, HDF_NO_PULL=1 keeps
# the checkout as it is.
apply_env_choices() {
  local step
  [ -n "${HDF_DRY_RUN:-}" ] && DRY_RUN="$HDF_DRY_RUN"
  [ -n "${HDF_YES:-}" ] && ASSUME_YES="$HDF_YES"
  [ -n "${HDF_NO_BACKUP:-}" ] && NO_BACKUP="$HDF_NO_BACKUP"
  [ -n "${HDF_UPDATE:-}" ] && UPDATE="$HDF_UPDATE"
  [ -n "${HDF_ONLY:-}" ] && ONLY="$HDF_ONLY"
  [ -n "${HDF_SKIP:-}" ] && SKIP="$HDF_SKIP"
  # HDF_LINK_ONLY: comma list of link targets (or prefixes) for the links step;
  # the graphical installer uses it to apply one group and leave the rest.
  [ -n "${HDF_LINK_ONLY:-}" ] && LINK_ONLY="$HDF_LINK_ONLY"
  [ -n "${HDF_NO_PULL:-}" ] && NO_PULL="$HDF_NO_PULL"
  [ -n "${HDF_STEPS:-}" ] || return 0
  STEPS_CHOSEN=1
  local IFS=','
  for step in $HDF_STEPS; do
    step="${step//[[:space:]]/}"
    case "$step" in
      all)        RUN_ALL=1 ;;
      packages)   RUN_PACKAGES=1 ;;
      links)      RUN_LINKS=1 ;;
      skills)     RUN_SKILLS=1 ;;
      mcp)        RUN_MCP=1 ;;
      providers)  RUN_PROVIDERS=1 ;;
      services)   RUN_SERVICES=1 ;;
      oracle)     RUN_ORACLE=1 ;;
      secrets)    RUN_SECRETS=1 ;;
      stack)      RUN_STACK=1 ;;
      preview)    DRY_RUN=1; RUN_ALL=1; UPDATE=0; NO_PULL=1 ;;
      '') ;;
      *) log_err "HDF_STEPS: unknown step '$step'"; exit 2 ;;
    esac
  done
}

# --- Libraries ----------------------------------------------------------------
for _lib in "$REPO_ROOT"/lib/*.sh; do
  # shellcheck source=/dev/null
  . "$_lib"
done
unset _lib

# --- Menu ---------------------------------------------------------------------
# The bootstrap takes no flags. At a terminal it shows what is missing and
# asks what to run; without a terminal it refuses, because a setup that asks
# for sudo and backs up files must never guess.

menu_status() {
  # Read-only preview for the choices below: what is present, what is not.
  local n c missing=() absent=0 total=0
  while IFS=$'\t' read -r n c _ || [ -n "${n:-}" ]; do
    case "$n" in '' | '#'*) continue ;; esac
    total=$((total + 1))
    if ! pkg_installed "$c"; then missing+=("$n"); absent=$((absent + 1)); fi
  done <"$REPO_ROOT/manifest/packages.tsv"
  printf '\n  hassan-dotfiles setup\n'
  printf '  ----------------------\n'
  printf '  packages : %d of %d present' "$((total - absent))" "$total"
  if [ "$absent" -gt 0 ]; then printf ' (missing: %s)\n' "${missing[*]}"; else printf '\n'; fi
  printf '  links    : %s\n' "$([ -L "$HOME/.config/hdf/knowledge/global-rules.md" ] && echo 'applied' || echo 'not applied yet')"
  printf '  skills   : %s\n' "$([ -d "$REPO_ROOT/configs/agents/skills" ] && echo 'fetched' || echo 'not fetched yet')"
  if [ -L "$HOME/.claude/commands/anti-slop.md" ] || [ -L "$HOME/.config/opencode/commands/anti-slop.md" ]; then
    printf '  commands : linked (Claude Code%s, OpenCode%s)\n' \
      "$([ -L "$HOME/.claude/commands/anti-slop.md" ] && echo '' || echo ' NOT')" \
      "$([ -L "$HOME/.config/opencode/commands/anti-slop.md" ] && echo '' || echo ' NOT')"
  else
    printf '  commands : not linked yet\n'
  fi
  printf '  proxy    : %s\n' "$(systemctl --user is-active litellm-proxy.service 2>/dev/null || echo 'not running or not installed')"
  printf '  seo      : %s\n' "$(
    n=0
    for u in canonry-serve limelit-serve openserp-serve; do
      [ "$(systemctl --user is-active "$u.service" 2>/dev/null || true)" = active ] && n=$((n + 1))
    done
    if [ -d "$HOME/.local/share/hdf/seo-stack" ]; then
      printf '%d/3 daemons up, %d apps in ~/.local/share/hdf/seo-stack' "$n" \
        "$(find "$HOME/.local/share/hdf/seo-stack" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l)"
    else
      printf '%d/3 daemons up, stack not prepared yet' "$n"
    fi
  )"
  printf '  oracle   : %s\n' "$([ -f "$HOME/.config/hdf/oracle.conf" ] && echo 'configured' || echo 'not configured yet')"
  printf '\n'
}

menu_show() {
  printf '%s\n' \
    '  What do you want to run?' \
    '    [1] Full setup           every step, including the checkout update' \
    '    [2] Links only           file symlinks, skill links, MCP shims' \
    '    [3] Packages only        install missing tools (asks before updates)' \
    '    [4] Skills only          fetch the latest skills, then link' \
    '    [5] MCP registrations    Claude MCP servers, including key-gated' \
    '    [6] Providers only       seed Codex config, provider commands, selections' \
    '    [7] Services only        install and start the LiteLLM proxy' \
    '    [8] Oracle VM only       write the VM config and probe reachability' \
    '    [9] Secrets only         create key placeholders, report missing keys' \
    '    [0] SEO stack only       native SEO daemons + self-hosted apps (needs Docker)' \
    '    [p] Preview              dry run of the full setup, changes nothing' \
    '    [q] Quit' \
    '' \
    '  Several at once are fine: "2 3" applies links, then packages.' \
    ''
}

# menu_pick — show status, ask, decode. Sets RUN_* / DRY_RUN etc. and exits on
# quit or an invalid answer, so main() never runs half a choice.
menu_pick() {
  local raw token
  local -a tokens
  if [ ! -t 0 ]; then
    log_err "bootstrap.sh needs a terminal for its menu; there are no flags. Run 'bash bootstrap.sh' directly."
    exit 2
  fi
  menu_status
  menu_show
  read -r -p '  Choice: ' raw || { printf '\n'; exit 0; }
  read -ra tokens <<<"$raw"
  [ "${#tokens[@]}" -gt 0 ] || { log_err 'nothing chosen'; exit 2; }
  for token in "${tokens[@]}"; do
    case "$token" in
      1)
        RUN_ALL=1
        if [ "$NO_PULL" = 0 ]; then PULL=1; fi ;;
      2) RUN_LINKS=1 ;;
      3) RUN_PACKAGES=1 ;;
      4) RUN_SKILLS=1 ;;
      5) RUN_MCP=1 ;;
      6) RUN_PROVIDERS=1 ;;
      7) RUN_SERVICES=1 ;;
      8) RUN_ORACLE=1 ;;
      9) RUN_SECRETS=1 ;;
      0) RUN_STACK=1 ;;
      p|P) DRY_RUN=1; RUN_ALL=1; UPDATE=0; NO_PULL=1 ;;
      q|Q) exit 0 ;;
      *) log_err "unknown choice: $token"; exit 2 ;;
    esac
  done
  log_info "selected: $raw"
}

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
  # vale sync downloads the Google/Microsoft/write-good style packages once
  # into ~/.config/vale/styles; without them `vale` exits 2 with "no config
  # file found" even though .vale.ini is linked. Idempotent and network-light.
  if command -v vale >/dev/null 2>&1 && [ -f "$HOME/.config/vale/.vale.ini" ]; then
    if [ ! -d "$HOME/.config/vale/styles/Google" ]; then
      if [ "$DRY_RUN" = 1 ]; then
        log_info "would run: vale sync (install Google, Microsoft, write-good styles)"
      else
        (cd "$HOME/.config/vale" && vale sync >/dev/null 2>&1) \
          || log_warn "vale sync failed; run it once: cd ~/.config/vale && vale sync"
      fi
    fi
  fi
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
  # Skill packs that ship a Python runtime (claude-seo) need their isolated
  # virtualenv built once after the files exist; it lives in ~/.local/share
  # (XDG data), never in the repo. Idempotent: doctor says ready => no work.
  local seo="$REPO_ROOT/scripts/install-claude-seo"
  if [ -x "$seo" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$seo" --dry-run || true
    else
      "$seo" || true
    fi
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
  # One command file, both agents: a file in configs/agents/commands/ gets a
  # link row for ~/.claude/commands/ and ~/.config/opencode/commands/ before
  # the links are applied, so a new command never reaches only one agent.
  local commands="$REPO_ROOT/scripts/install-agent-commands"
  if [ -n "$LINK_ONLY" ]; then
    : # a filtered run (graphical installer) applies only the chosen rows
  elif [ -x "$commands" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$commands" --apply --dry-run || failed=1
    else
      "$commands" --apply || failed=1
    fi
  else
    log_warn "missing executable: $commands"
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
  local oc_plugins="$REPO_ROOT/scripts/install-opencode-plugins"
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
  # OpenCode has no plugin install step: it resolves the `plugins` array in its
  # own config. This keeps that array equal to manifest/opencode-plugins.txt so
  # the same plugin list reaches both agents.
  if [ ! -x "$oc_plugins" ]; then
    log_err "missing executable: $oc_plugins"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$oc_plugins" --dry-run || failed=1
  else
    "$oc_plugins" || failed=1
  fi
  # Claude Desktop keeps its own mcpServers file (~/.config/Claude/
  # claude_desktop_config.json), outside both agents above. The writer merges
  # the same manifests into it and keeps unknown keys; without Claude Desktop
  # installed it only reports that it found nothing to update.
  local desktop="$REPO_ROOT/scripts/install-desktop-mcp"
  if [ -x "$desktop" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$desktop" --dry-run || failed=1
    else
      "$desktop" || failed=1
    fi
  else
    log_warn "missing executable: $desktop"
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

step_stack() {
  # Two halves, both optional on a fresh machine:
  #   - native daemons (canonry, limelit, openserp) as systemd user units;
  #   - Docker platforms cloned into ~/.local/share/hdf/seo-stack and started
  #     only when Docker is installed (it is an apt row, so it needs sudo).
  # A missing binary or Docker is a warning: the rest of the bootstrap must
  # still finish, and the next run picks up where this one stopped.
  local services="$REPO_ROOT/scripts/install-seo-services"
  local stack="$REPO_ROOT/scripts/install-seo-stack"
  local failed=0
  if [ -x "$services" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$services" --dry-run || failed=1
    else
      "$services" || failed=1
    fi
  else
    log_warn "missing executable: $services"
  fi
  if [ -x "$stack" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$stack" --dry-run || failed=1
    else
      "$stack" || failed=1
    fi
  else
    log_warn "missing executable: $stack"
  fi
  # The content-integrity apps (Noplag, Plagcheck, Veritext, SearXNG) clone into
  # their own directory with the same runner; Docker-less machines just get the
  # status, as with the SEO stack.
  local integrity="$REPO_ROOT/scripts/install-content-integrity"
  if [ -x "$integrity" ]; then
    if [ "$DRY_RUN" = 1 ]; then
      "$integrity" --dry-run || failed=1
    else
      "$integrity" || failed=1
    fi
  else
    log_warn "missing executable: $integrity"
  fi
  return "$failed"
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
# Fill in your own VM: ORACLE_HOST is its tailnet MagicDNS name and
# ORACLE_FALLBACK_IP the public IP used when DNS or the tailnet is unavailable.
# Until one of the two is set, `oracle` refuses to run and says so.
ORACLE_HOST=
ORACLE_USER=ubuntu
ORACLE_IDENTITY=$HOME/.ssh/id_ed25519
ORACLE_FALLBACK_IP=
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
  identity="${ORACLE_IDENTITY:-$HOME/.ssh/id_ed25519}"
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
  apply_env_choices
  if [ "$STEPS_CHOSEN" = 0 ]; then
    menu_pick
  fi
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
  # Shims are part of linking: the links choice alone must be enough to expose
  # the MCP binaries on a fresh machine. Links run first because a shim target
  # can itself be a linked repo file (content-integrity-mcp under ~/.config/hdf), and a
  # shim created before its target exists would point at nothing.
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_SKILLS" = 1 ]; then
    # Fetch before linking: links resolve into configs/agents/skills, and a
    # fresh clone has none of those directories yet. Choosing links without
    # skills does not fetch, so it links what is already there.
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
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_STACK" = 1 ]; then
    step_stack || failed=1
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_ORACLE" = 1 ]; then
    step_oracle || failed=1
  fi
  step_summary
  return "$failed"
}

main
