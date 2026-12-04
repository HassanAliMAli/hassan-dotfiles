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
# `python3 scripts/providers sync` writes ~/.config/hdf/providers.map with one
# `ENV_KEY<TAB>absolute-key-path` line per provider. Keys live outside this
# repo, chmod 600, and are never committed. Missing files are skipped and an
# already-set variable is never overwritten.
let provider_map = ($nu.home-dir | path join ".config" "hdf" "providers.map")
if ($provider_map | path exists) {
    let rows = (
        open --raw $provider_map
        | lines
        | parse --regex '^(?<key>[A-Z][A-Z0-9_]*)\t(?<path>/.+)$'
    )
    let pairs = (
        $rows
        | each {|row|
            if (($row.key in ($env | columns)) or (not ($row.path | path exists))) {
                null
            } else {
                let value = (open --raw $row.path | str trim)
                if ($value | is-empty) { null } else { {key: $row.key, value: $value} }
            }
        }
        | where {|pair| $pair != null }
    )
    let values = ($pairs | reduce --fold {} {|pair, acc| $acc | upsert $pair.key $pair.value })
    if not ($values | is-empty) {
        load-env $values
    }
}
