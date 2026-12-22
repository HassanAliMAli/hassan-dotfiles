# ~/dotfiles/nushell/autoload/commands.nu
# Symlinked to ~/.config/nushell/autoload/commands.nu
# Interactive helpers kept out of config.nu.

def greeting [] {
    print "
+--------------------------------------------------+
|                                                  |
|  > Initializing Workspace...                     |
|  > Loading Projects...        [██████████] 100%  |
|  > Authentication...          SUCCESS            |
|                                                  |
|        Welcome back, explorer! 🚀                 |
|                                                  |
+--------------------------------------------------+
"
}

# Searchable, verified LazyVim keymaps.
# Data: ~/.config/nushell/data/lazyvim-keymaps.json
# Source: https://www.lazyvim.org/keymaps (LazyVim v16.0.0)
def lazyvim-keys [
    query?: string
    --all (-a)              # include extras and conditional keys
    --section (-s): string  # filter by section, e.g. lsp / snacks / trouble
    --mode (-m): string     # filter by mode, e.g. n / i / x
] {
    let data_path = ($nu.default-config-dir | path join "data" "lazyvim-keymaps.json")
    if not ($data_path | path exists) {
        error make { msg: $"LazyVim keymap data not found at ($data_path)" }
    }

    let data = (open $data_path)
    let q = ($query | default "" | str lowercase | str trim)
    let sec = ($section | default "" | str lowercase | str trim)
    let mode = ($mode | default "" | str lowercase | str trim)

    let base = (
        $data.sections
        | where {|s| ($all or $s.installed) }
        | each {|s|
            $s.entries
            | where {|e| ($all or $e.available) }
            | each {|e|
                {
                    key: $e.key
                    action: $e.desc
                    mode: ($e.modes | str join ",")
                    section: $s.name
                    status: $e.status
                }
            }
        }
        | flatten
        | where {|r| $sec == "" or (($r.section | str lowercase) | str contains $sec) }
        | where {|r| $mode == "" or (($r.mode | str lowercase) | str contains $mode) }
    )

    # Key matches win over description matches, so "ff" does not list every
    # buffer shortcut whose description happens to contain "ff".
    let key_hits = ($base | where {|r| (($r.key | str lowercase) | str contains $q) })
    let hits = (
        if $q == "" {
            $base
        } else if not ($key_hits | is-empty) {
            $key_hits
        } else {
            $base | where {|r| (($"($r.action) ($r.section)" | str lowercase) | str contains $q) }
        }
    )

    if ($hits | is-empty) {
        print $"No LazyVim shortcuts match '(($query | default ''))'."
        return
    }

    if $all {
        $hits | select key action mode section status
    } else {
        $hits | select key action mode section
    }
}

def cheatsheet [] {
    let groups = [
        {
            name: "Files & search"
            items: [
                ["<Space>ff" "Find files (root)"]
                ["<Space>fg" "Find files (git)"]
                ["<Space>fr" "Recent files"]
                ["<Space>/" "Grep (root)"]
                ["<Space>e" "Explorer (root)"]
                ["<Space>sk" "Keymaps (searchable)"]
            ]
        }
        {
            name: "Buffers & windows"
            items: [
                ["<S-h>" "Previous buffer"]
                ["<S-l>" "Next buffer"]
                ["<Space>bd" "Delete buffer"]
                ["<C-h/j/k/l>" "Move between windows"]
                ["<Space>-" "Split below"]
                ["<Space>|" "Split right"]
                ["<Space>wd" "Delete window"]
                ["<Space>wm" "Toggle zoom"]
            ]
        }
        {
            name: "Tabs"
            items: [
                ["<Space><Tab><Tab>" "New tab"]
                ["<Space><Tab>d" "Close tab"]
                ["<Space><Tab>]" "Next tab"]
                ["<Space><Tab>[" "Previous tab"]
            ]
        }
        {
            name: "LSP & code"
            items: [
                ["gd" "Goto definition"]
                ["gr" "References"]
                ["K" "Hover"]
                ["<Space>ca" "Code action"]
                ["<Space>cr" "Rename"]
                ["<Space>cf" "Format"]
                ["<Space>ss" "LSP symbols"]
                ["<Space>cd" "Line diagnostics"]
                ["]d / [d" "Next / prev diagnostic"]
            ]
        }
        {
            name: "Git"
            items: [
                ["<Space>gs" "Git status"]
                ["<Space>gd" "Git diff (hunks)"]
                ["<Space>gl" "Git log"]
                ["<Space>gb" "Git blame line"]
                ["<Space>gf" "Current file history"]
            ]
        }
        {
            name: "Editing"
            items: [
                ["gcc" "Comment line (built-in)"]
                ["gco / gcO" "Comment below / above"]
                ["<Space>uw" "Toggle wrap"]
                ["<Space>us" "Toggle spelling"]
                ["<Space>ul" "Toggle line numbers"]
            ]
        }
        {
            name: "Lists & diagnostics"
            items: [
                ["<Space>xx" "Diagnostics (Trouble)"]
                ["<Space>xQ" "Quickfix list (Trouble)"]
                ["<Space>xt" "Todo (Trouble)"]
                ["]q / [q" "Next / prev quickfix"]
                ["<Space>xl" "Location list"]
            ]
        }
        {
            name: "Terminal & session"
            items: [
                ["<C-/>" "Terminal (root)"]
                ["<Space>ft" "Terminal (root)"]
                ["<Space>fT" "Terminal (cwd)"]
                ["<Space>qs" "Restore session"]
                ["<Space>ql" "Restore last session"]
                ["<Space>qq" "Quit all"]
            ]
        }
        {
            name: "Help"
            items: [
                ["<Space>" "which-key menu"]
                ["<Space>?" "Buffer keymaps"]
                ["<C-w><space>" "Window hydra"]
            ]
        }
    ]

    print $"(ansi cyan_bold)LazyVim quick reference(ansi reset)  (ansi dark_gray)· leader = Space(ansi reset)"
    print $"(ansi dark_gray)Full list: lazyvim-keys <query>   ·   all sections: lazyvim-keys --all(ansi reset)"
    print ""
    for group in $groups {
        print $"(ansi cyan_bold)($group.name)(ansi reset)"
        for item in $group.items {
            let key = ($item.0 | fill -w 22)
            print $"  (ansi yellow_bold)($key)(ansi reset) ($item.1)"
        }
        print ""
    }
    print $"(ansi dark_gray)WezTerm: Ctrl+C copies a selection, Ctrl+V pastes, Ctrl+Q = Vim visual block.(ansi reset)"
}
