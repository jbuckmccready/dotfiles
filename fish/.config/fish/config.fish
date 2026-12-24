# Nothing to do if not running interactively
if not status is-interactive
	return 0
end

# Ghostty's shell integration
if test -n "$GHOSTTY_RESOURCES_DIR"
    source $GHOSTTY_RESOURCES_DIR/shell-integration/fish/vendor_conf.d/ghostty-shell-integration.fish
end

# Color scheme
fish_config theme choose "Catppuccin Mocha"

# Hydro prompt settings
set -g hydro_symbol_start \n
set -g hydro_color_pwd $fish_color_cwd
set -g hydro_color_prompt b4befe # catppuccin lavender
set -g hydro_color_git $fish_color_comment
set -g hydro_color_duration $fish_color_gray
set -g hydro_symbol_git_dirty "*"
set -g hydro_multiline true


abbr -a nv "nvim"
abbr -a ls "lsd"
abbr -a l 'lsd -l'
abbr -a la 'lsd -lA'
function lt --description 'lsd tree with optional depth'
    if test (count $argv) -gt 0
        lsd --tree --depth $argv[1]
    else
        lsd --tree
    end
end

function lta --description 'lsd tree with hidden files and optional depth'
    if test (count $argv) -gt 0
        lsd --tree -A --depth $argv[1]
    else
        lsd --tree -A
    end
end
abbr -a las 'lsd -lA --total-size'

# fzf connect to tmux session (really simple, using tmux prefix + T most of the time)
abbr -a fzfs 'sesh connect $(sesh list | fzf)'

# fzf open to edit in neovim
abbr -a fzfe "fzf --multi --bind 'enter:become(nvim {+})'"

# fzf open with system open command
if test (uname) = Darwin
    abbr -a fzfo "fzf --multi --bind 'enter:become(open {+})'"
else
    # xdg-open accepts one path at a time; fzf quotes each selected path.
    abbr -a fzfo "fzf --multi --bind 'enter:become(for file in {+}; xdg-open \$file; end)'"
end

# Launch lazygit with default config
abbr -a lg "lazygit"
# Launch lazygit with config setup to use difftastic
abbr -a lgt "lazygit --use-config-file ~/.config/lazygit/difftastic-config.yml"

# Remove the greeting message.
set -U fish_greeting

# mise integration
if command -q mise
    mise activate fish | source
end

# zoxide integration
if command -q zoxide
    zoxide init fish | source
    abbr -a cd "z"
end

# fzf shell integration
if command -q fzf
    fzf --fish | source
end

# direnv integration
if command -q direnv
    direnv hook fish | source
end
