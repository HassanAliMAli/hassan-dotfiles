# ~/dotfiles/nushell/autoload/prompt-right.nu
# Symlinked to ~/.config/nushell/autoload/prompt-right.nu
# User autoload runs after the Starship integration, so this replaces the
# Starship right prompt with a compact clock + exit status.
$env.PROMPT_COMMAND_RIGHT = {||
    let exit_code = ($env.LAST_EXIT_CODE? | default 0)
    let time = (date now | format date "%H:%M:%S")
    if $exit_code != 0 {
        $"($time) | (ansi red_bold)✗($exit_code)(ansi reset)"
    } else {
        $"($time) | (ansi green_bold)✔(ansi reset)"
    }
}
