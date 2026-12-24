## Summary

Dotfiles managed using [GNU stow](https://www.gnu.org/software/stow/)

## Usage

```sh
# each stow command will add symlink to file system according to path in the stow package
stow nvim
stow tmux
# etc., `stow {package}` for each one you want to install
```

### Native Windows

Use PowerShell 7 as your normal Windows user. If Windows PowerShell blocks scripts,
install PowerShell 7 with `winget install --id Microsoft.PowerShell -e` and open it.
Run from the checkout. Preview with `-WhatIf`.
The default links both configs. Select one with `-Package nvim` or `-Package psmux`.

```powershell
.\setup-windows.ps1 -WhatIf
.\setup-windows.ps1 -Install
```

Omit `-Install` to create links only. WinGet installs missing applications for the
selected packages without requesting upgrades. The psmux package uses PowerShell 7
and opens scrollback in Neovim. Language toolchains and Neovim plugin prerequisites
are separate installs.

| Junction | Target in this checkout |
| --- | --- |
| `%LOCALAPPDATA%\nvim` | `nvim/.config/nvim` |
| `%USERPROFILE%\.config\psmux` | `psmux/.config/psmux` |

Edits through either path change the same files. Existing matching junctions are
kept. Reconcile conflicts before rerunning. The script leaves terminal profiles
and running sessions alone.

Open a fresh terminal and run `psmux.exe new -A -s dev` to start or resume work.
Press Ctrl+A, release, then press `|` or `-` to split, `h/j/k/l` to move, or
`d` to detach. Prefix followed by `\` opens scrollback in Neovim.
**Prefix followed by `x` closes the pane immediately.**

## Tools Notes

- ghostty terminal with Zed Mono Nerd Font
- fzf (from shell and used by neovim plugins)
- ripgrep (also used from neovim)
- fd (also used from neovim)
- zoxide
- fish shell
- tmux with vim-tmux-navigator plugin
- neovim
- lazygit
- delta and difftastic for diffs

## Machine-Local Config

Some settings are machine-specific and not tracked in this repo. Git is configured to include `~/.gitconfig.local` for per-machine overrides (e.g., SSH signing key):

```sh
# ~/.gitconfig.local
[user]
	signingkey = key::ssh-ed25519 <your-key-here>
```

## Install Notes

### SSH for development machines

The `ssh` package manages only the OpenSSH client config. Keep `~/.ssh` a real private directory. Review and reconcile any existing config before linking.

```sh
mkdir -p ~/.ssh
chmod 700 ~/.ssh
cd ~/dotfiles
stow --no-folding ssh
```

Define the other computers in a local `~/.ssh/config.local` file with mode 600. Give each its real Tailscale DNS name and remote OS account. Repeat for the other aliases as needed.

```sshconfig
Host linux
    HostName <verified-tailnet-dns-name>
    User <remote-login>
```

The aliases `mac`, `linux` and `win` use only the dedicated development identity. An unmapped alias resolves to `unconfigured.invalid`. Check an alias with `ssh -G linux`. Keep unrelated hosts and Git signing separate.

Generate a fresh, passphrase-protected `~/.ssh/id_ed25519_dev` on each client if one does not already exist. Exchange only the `.pub` files. Keep keys, local host mappings, known hosts and authorized keys outside this repository. The Stow package does not enable incoming logins.

### Updating Pi

Use npm directly to update the Pi CLI to the newest release that is at least seven days old. For npm installs, `pi update` passes `--min-release-age=0`, overriding the delay in `~/.npmrc`.

```sh
npm install -g --ignore-scripts --min-release-age=7 @earendil-works/pi-coding-agent@latest
pi --version
```

After running `stow npm`, you can omit `--min-release-age=7` because [npm/.npmrc](npm/.npmrc) sets it by default.

### Neovim Plugins

**nvim-treesitter**:
Requires `tree-sitter` CLI to be installed:

```sh
cargo install --locked tree-sitter-cli
```

**snacks.nvim**:
Image preview in the file picker requires ImageMagick (`magick`/`identify`):

```sh
brew install imagemagick
```

### Fish

Install Fish:

```sh
# macOS
brew install fish

# Omarchy/Arch
omarchy pkg add fish
```

Create the Fish config directory before stowing so GNU Stow links the tracked config files into a real local directory. This keeps Fisher-managed plugin files out of the dotfiles repo.

```sh
mkdir -p ~/.config/fish
stow --no-folding fish
```

Do not change the account shell on Omarchy. Keep bash as the default shell and launch Fish from Ghostty instead.

Initialize completions:

```fish
fish_update_completions
```

Install Fisher. Fisher uses the tracked `~/.config/fish/fish_plugins` file to install and manage plugins:

```fish
curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
fisher install jorgebucaran/fisher
fisher update
```

Currently tracked Fish plugins:

```text
jorgebucaran/fisher
jorgebucaran/hydro
```

Fisher-managed files under `~/.config/fish/functions` and `~/.config/fish/conf.d` should not be committed to this repo. Only `fish_plugins` and intentional Fish configuration should be tracked.

### Tmux

Create the config directory before stowing so GNU Stow links `tmux.conf` into a real local directory. This keeps TPM plugins out of the dotfiles repo.

```sh
mkdir -p ~/.config/tmux
stow --no-folding tmux
```

Install TPM under the XDG tmux config directory:

```sh
mkdir -p ~/.config/tmux/plugins
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
```

Install plugins from inside tmux with prefix + I. The prefix is ctrl-a:

```sh
tmux
```

```text
ctrl-a I
```

#### Windows Terminal (WSL)

Windows Terminal doesn't natively send CSI-u key sequences for modified keys like Shift+Enter. To make Shift+Enter work correctly in Pi (for inserting newlines), add this keybinding to your Windows Terminal `settings.json` (`Ctrl+Shift+,`):

```json
{
  "command": {
    "action": "sendInput",
    "input": "\u001b[13;2u"
  },
  "keys": "shift+enter"
}
```

### Bat

```sh
stow bat
bat cache --build
```

### Voxtype

Use Handy on macOS and Windows, and Voxtype on Linux.

Voxtype uses the `parakeet-unified-en-0.6b` model, configured for streaming output. It requires the ONNX AVX2 backend.

```sh
stow voxtype
voxtype setup --download --model parakeet-unified-en-0.6b
sudo voxtype setup onnx --enable
systemctl --user restart voxtype
```

Verify the active backend:

```sh
voxtype setup gpu --status
```
