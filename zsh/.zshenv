# Also loaded for noninteractive commands such as ssh mac 'tmux -V'.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export PI_HOST_TMPDIR="$HOME/.pi/tmp"
export EDITOR=nvim
export KUBE_EDITOR="$EDITOR"
export SUDO_EDITOR="$EDITOR"
export GOPATH="$HOME/go"

export FZF_DEFAULT_OPTS="--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a --multi"

# Keep the first occurrence of each directory, including inherited entries.
typeset -U path PATH
if [[ -r "$HOME/.cargo/env" ]]; then
    . "$HOME/.cargo/env"
fi
if [[ -r "$HOME/.local/bin/env" ]]; then
    . "$HOME/.local/bin/env"
fi

path=(
    "$HOME/bin/clickhouse-server/usr/local/bin"
    "$HOME/bin/clickhouse-server/usr/bin"
    "$GOPATH/bin"
    "$HOME/bin"
    "$HOME/.cargo/bin"
    "$HOME/.local/bin"
    "$HOME/.bun/bin"
    "$HOME/.claude/skills/shortcut"
    "$path[@]"
)

case $OSTYPE in
    darwin*)
        path=(
            /opt/homebrew/opt/e2fsprogs/sbin
            /opt/homebrew/opt/go@1.24/libexec/bin
            /opt/homebrew/opt/node@22/bin
            /opt/homebrew/bin
            /opt/homebrew/sbin
            /Applications/Docker.app/Contents/Resources/bin
            "$path[@]"
        )
        if [[ -x /opt/homebrew/opt/go@1.24/libexec/bin/go ]]; then
            export GOROOT=/opt/homebrew/opt/go@1.24/libexec
        fi
        ;;
    linux*)
        if [[ -d /usr/share/omarchy ]]; then
            export OMARCHY_PATH=/usr/share/omarchy
        elif [[ -d "$HOME/.local/share/omarchy" ]]; then
            export OMARCHY_PATH="$HOME/.local/share/omarchy"
            path=("$OMARCHY_PATH/bin" "$path[@]")
        fi
        ;;
esac
