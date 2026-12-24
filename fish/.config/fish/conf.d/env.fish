set -q XDG_CONFIG_HOME[1]; or set -gx XDG_CONFIG_HOME $HOME/.config
set -gx PI_HOST_TMPDIR $HOME/.pi/tmp

set -gx EDITOR nvim
set -gx KUBE_EDITOR $EDITOR
set -gx SUDO_EDITOR $EDITOR
set -gx MANROFFOPT -c
set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"

set -gx GOPATH $HOME/go

set -gx FZF_DEFAULT_OPTS "--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a --multi"

# Keep the same priority as zsh/.zshenv without changing universal fish_user_paths.
fish_add_path --path --move \
    $HOME/bin/clickhouse-server/usr/local/bin \
    $HOME/bin/clickhouse-server/usr/bin \
    $GOPATH/bin \
    $HOME/bin \
    $HOME/.cargo/bin \
    $HOME/.local/bin \
    $HOME/.bun/bin \
    $HOME/.claude/skills/shortcut

switch (uname)
    case Darwin
        if test -x /opt/homebrew/bin/brew
            env SHELL=(status fish-path) /opt/homebrew/bin/brew shellenv | source
        end

        fish_add_path --path --move \
            /opt/homebrew/opt/e2fsprogs/sbin \
            /opt/homebrew/opt/go@1.24/libexec/bin \
            /opt/homebrew/opt/node@22/bin \
            /opt/homebrew/bin \
            /opt/homebrew/sbin \
            /Applications/Docker.app/Contents/Resources/bin

        if test -x /opt/homebrew/opt/go@1.24/libexec/bin/go
            set -gx GOROOT /opt/homebrew/opt/go@1.24/libexec
        end

        if test -r $HOME/.local/bin/env.fish
            source $HOME/.local/bin/env.fish
        end
    case Linux
        if test -d /usr/share/omarchy
            set -gx OMARCHY_PATH /usr/share/omarchy
        else if test -d $HOME/.local/share/omarchy
            set -gx OMARCHY_PATH $HOME/.local/share/omarchy
            fish_add_path --path --move $OMARCHY_PATH/bin
        end
end

if command -q fish
    set -gx SHELL (command -v fish)
else
    set -gx SHELL (status fish-path)
end
