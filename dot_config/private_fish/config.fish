if test -x /opt/homebrew/bin/brew
    eval (/opt/homebrew/bin/brew shellenv)
else if test -x /usr/local/bin/brew
    eval (/usr/local/bin/brew shellenv)
end

fish_add_path -g $HOME/.local/bin

if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end

if test -d $HOME/.antigravity/antigravity/bin
    fish_add_path -g $HOME/.antigravity/antigravity/bin
end

set -gx EDITOR nvim
set -gx VISUAL nvim

if status is-interactive
    if command -q starship
        starship init fish | source
    end
    if command -q atuin
        atuin init fish | source
    end
    if command -q zoxide
        zoxide init fish | source
    end

    if command -q bat
        alias cat bat
    else if command -q batcat
        alias cat batcat
    end
    command -q eza; and alias ls eza
    command -q rg; and alias grep rg
    if command -q fd
        alias find fd
    else if command -q fdfind
        alias fd fdfind
        alias find fdfind
    end
end
