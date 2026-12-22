# ~/dotfiles/nushell/config.nu
# Symlinked to ~/.config/nushell/config.nu

# --- Editor and pager -------------------------------------------------------
$env.EDITOR = "nvim"
$env.VISUAL = "nvim"
$env.PAGER = "batcat"

# --- Shell behaviour --------------------------------------------------------
$env.config.show_banner = false

# --- History ----------------------------------------------------------------
$env.config.history.file_format = "sqlite"
$env.config.history.max_size = 1_000_000
$env.config.history.sync_on_enter = true
$env.config.history.isolation = false

# --- Shift+Arrow selection --------------------------------------------------
# Reedline owns the editable command buffer and handles Unicode selections.
$env.config.keybindings = ($env.config.keybindings | append (
    [
        [keycode, edit];
        [left, MoveLeft]
        [right, MoveRight]
        [up, MoveLineUp]
        [down, MoveLineDown]
        [home, MoveToLineStart]
        [end, MoveToLineEnd]
    ] | each {|binding|
        {
            name: $"select_($binding.keycode)"
            modifier: shift
            keycode: $binding.keycode
            mode: [emacs vi_insert]
            event: {edit: $binding.edit, select: true}
        }
    }
))

# --- Commands ---------------------------------------------------------------
def --env mkcd [dir: path] {
    mkdir $dir
    cd $dir
}

# Starship and zoxide are loaded from vendor/autoload
# (~/.local/share/nushell/vendor/autoload/{starship,zoxide}.nu).
# Local interactive helpers (greeting, cheatsheet) live in autoload/commands.nu.

# --- Aliases ----------------------------------------------------------------
alias ls = eza
alias ll = eza -lh
alias la = eza -lah
alias lt = eza --tree
alias cat = batcat
alias find = fd
alias grep = rg
alias c = clear

alias g = git
alias gs = git status
alias ga = git add
alias gc = git commit
alias gp = git push
alias gl = git pull
alias gd = git diff
alias gb = git branch
alias gco = git checkout
