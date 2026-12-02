# ~/dotfiles/nushell/env.nu
# Symlinked to ~/.config/nushell/env.nu
# Loaded before config.nu.

# --- PATH -------------------------------------------------------------------
$env.PNPM_HOME = ($nu.home-dir | path join ".local/share/pnpm")
$env.PATH = (
    $env.PATH
    | prepend [
        ($nu.home-dir | path join ".opencode/bin")
        ($nu.home-dir | path join ".mimocode/bin")
        ($nu.home-dir | path join ".local/bin")
        ($nu.home-dir | path join ".npm-global/bin")
        ($env.PNPM_HOME | path join "bin")
    ]
    | uniq
)

# --- Secrets ----------------------------------------------------------------
# CodeCraft API key shared with OpenCode. The key lives outside this repo,
# chmod 600, and is never committed.
let codecraf_key_file = ($nu.home-dir | path join ".config" "secrets" "codecraf.key")
if ($codecraf_key_file | path exists) {
    let codecraf_key = (open --raw $codecraf_key_file | str trim)
    if not ($codecraf_key | is-empty) {
        $env.CODECRAFT_API_KEY = $codecraf_key
    }
}

# Token Harbor API key used by Codex, Qwen Code, Command Code, and OpenCode.
# The key lives outside this repo, chmod 600, and is never committed.
let tokenharbor_key_file = ($nu.home-dir | path join ".config" "secrets" "tokenharbor.key")
if ($tokenharbor_key_file | path exists) {
    let tokenharbor_key = (open --raw $tokenharbor_key_file | str trim)
    if not ($tokenharbor_key | is-empty) {
        $env.TOKENHARBOR_API_KEY = $tokenharbor_key
    }
}
if not ("TOKENHARBOR_MODEL" in $env) {
    $env.TOKENHARBOR_MODEL = "deepseek-v4.1-flash:free"
}
