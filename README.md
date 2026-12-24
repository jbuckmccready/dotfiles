# Dotfiles

Use [GNU Stow](https://www.gnu.org/software/stow/) on Omarchy and macOS to
link selected packages into your home directory. For [native Windows](#native-windows),
use the PowerShell setup script.

Keep the checkout at `~/dotfiles` so the [Sesh shortcuts](sesh/.config/sesh/sesh.toml)
can find it. Edit configuration in this checkout. For example, Stow links
`~/.config/tmux/tmux.conf` to [tmux.conf](tmux/.config/tmux/tmux.conf).

## Choose packages

| Workflow | Packages | Requirements |
| --- | --- | --- |
| [Terminal](#terminal) | `bat lsd fish ghostty tmux sesh` | Matching apps, Lilex Nerd Font, fzf, fd, ripgrep, zoxide |
| [Git](#git-and-signing) | `delta git lazygit` | Git, delta, difftastic, Git LFS, LazyGit, SSH signing key |
| [Remote development](#remote-development) | `ssh` | OpenSSH client and a verified destination |
| [Editor](#neovim) | `npm nvim` | Neovim, Node.js, stable Rust, tree-sitter CLI and build tools |
| [Omarchy desktop](#omarchy-desktop) | `hypr` | Hyprland and the terminal packages |
| [Pi](#pi) | `pi` | Pi CLI and Node.js with npm |

Review `voxtype`, `omarchy`, `alacritty`, `zsh`, `gondolin` and `srt` individually
before installing them. Some include platform-specific paths or hooks.

## Link packages with Stow

Install Stow and the tools for your chosen packages first. On macOS, install
Stow and Fish with `brew install stow fish`. For Linux, see
[Omarchy dependencies](#omarchy-dependencies).

Run Stow from the checkout root. Preview the terminal group with the first
Stow command. Back up conflicting files or symlinks and reconcile them before
running the second command.

```sh
cd ~/dotfiles
mkdir -p ~/.config/fish ~/.config/tmux
stow --simulate --verbose --no-folding --target="$HOME" bat lsd fish ghostty tmux sesh
stow --verbose --no-folding --target="$HOME" bat lsd fish ghostty tmux sesh
```

Use the same preview and apply steps for other groups. Check the special
instructions for [SSH](#remote-development) and [Pi](#pi) first.
`--no-folding` keeps directories local so plugin managers can write files
outside the checkout. Avoid `--adopt` because it moves existing files into the
package.

### Omarchy dependencies

Choose the commands for the tools you need. Omarchy may already provide some
of them. [Sesh](https://github.com/joshmedeski/sesh) is available as `sesh-bin`
in the AUR.

```sh
omarchy pkg add stow fish ghostty tmux bat lsd fzf fd ripgrep zoxide ttf-lilex-nerd
omarchy pkg aur add sesh-bin
omarchy pkg add git-delta difftastic git-lfs lazygit
omarchy pkg add-curated github-cli
omarchy pkg add neovim imagemagick rustup
omarchy install dev-env node
omarchy install dev-env go
rustup default stable
rustup component add rust-analyzer rustfmt
mise use --global zig@0.15.1 terraform@latest
```

Fish activates mise when available. In other shells, use `mise exec -- <command>`
to run a tool from the mise environment.

## Terminal

### Ghostty and Fish

Ghostty launches Fish and uses Lilex Nerd Font with Catppuccin Mocha. On
Omarchy, keep Bash as the account shell. Run `ghostty +validate-config` before
selecting Ghostty with `omarchy default terminal ghostty`.

In Fish, bootstrap [Fisher](https://github.com/jorgebucaran/fisher) if it is
missing. Leave `fisher_path` unset so Fisher installs plugins under
`~/.config/fish`. Stow manages the [plugin list](fish/.config/fish/fish_plugins)
and hand-written configuration.

```fish
if not type -q fisher
    curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
end
fisher update
fisher list
fish_update_completions
bat cache --build
```

Check that `fisher list` includes Fisher and Hydro. The `fzfo` abbreviation
opens selected files with `open` on macOS and `xdg-open` on Linux.

### tmux and Sesh

Install [TPM](https://github.com/tmux-plugins/tpm) once, then start or resume
a development session.

```sh
mkdir -p ~/.config/tmux/plugins
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
tmux new -A -s dev
```

Press **Ctrl+A**, release it, then press **Shift+I** to install plugins.
The Sesh picker uses `fzf-tmux`. Its optional `k9s` entry requires `k9s`.

| After Ctrl+A | Action |
| --- | --- |
| `\|` or `-` | Split side by side or top and bottom |
| `h` `j` `k` `l` | Move between panes |
| `H` `J` `K` `L` | Resize by five cells |
| `T` | Open the Sesh picker |
| `\` | Open pane history in Neovim |
| `d` | Detach and leave the session running |
| `x` | **Close the active pane immediately** |

Run `tmux new -A -s dev` again to reattach. When SSH starts the tmux server
and `/usr/bin/fish` exists, new panes use Fish.

## Git and signing

Review the identity in [git/.gitconfig](git/.gitconfig) before committing.
Git signs commits with SSH and reads per-machine overrides from
`~/.gitconfig.local`. For example, if your signing key is loaded in an agent,
point Git to its public key.

```ini
[user]
    name = Your Name
    email = you@example.com
    signingkey = ~/.ssh/id_ed25519_signing.pub
```

Configure trusted signing identities in `~/.ssh/git_allowed_signers`. Verify
a signed test commit with `git verify-commit HEAD`. Check repository access
with `git ls-remote origin HEAD` and GitHub CLI authentication with `gh auth status`.
Keep signing and GitHub identities separate from development keys.

## Remote development

The [SSH package](ssh/.ssh/config) configures the OpenSSH client. Each
destination needs its own SSH server and access policy. On Unix, keep `~/.ssh`
as a real directory. If `~/.ssh/config` exists, back it up and reconcile its
host entries in `~/.ssh/config.local` before linking the package.

```sh
mkdir -p ~/.ssh
chmod 700 ~/.ssh
cd ~/dotfiles
stow --simulate --no-folding ssh
stow --no-folding ssh
```

Create `~/.ssh/config.local` with mode `600`. Add a block for each remote
computer, replacing both placeholders with verified values.

```sshconfig
Host linux
    HostName <verified-tailnet-dns-name>
    User <remote-login>
```

The `mac`, `linux` and `win` aliases use `~/.ssh/id_ed25519_dev`. Unmapped
aliases resolve to `unconfigured.invalid`. Use `ssh -G linux` to check the
hostname, user and identity file before connecting.

Generate a separate passphrase-protected Ed25519 key on each client if the
pair is absent. Exchange only public keys and verify fingerprints before
authorizing access. Keep host mappings, keys, known hosts and authorized keys
outside this repository. Verify the server's host key on first connection.

```sh
ssh -t linux 'tmux new -A -s dev'
ssh -t mac 'tmux new -A -s dev'
ssh -t win 'psmux.exe new -A -s dev'
```

## Neovim

Back up any existing `~/.config/nvim` directory as a unit before linking
`nvim`. Install the tree-sitter CLI for parsers and ImageMagick for Snacks
image previews. The blink.cmp build uses stable Rust.

```sh
cargo install --locked tree-sitter-cli
nvim --headless '+Lazy! restore' +qa
```

On macOS, use `brew install imagemagick` for image previews. On Omarchy,
select Neovim with `omarchy default editor nvim` if desired.

[Mason's server list](nvim/.config/nvim/init.lua) includes `zls@0.15.1`.
Match the Zig toolchain to that version. Install Prettier, StyLua and shfmt
for formatting. Let parser installation finish, then run
`:checkhealth mason conform blink.cmp snacks vim.lsp`. Review any changes
to `lazy-lock.json` before committing.

## Omarchy desktop

After linking `hypr`, run `hyprctl reload` and check `hyprctl configerrors`.
The monitor fallback uses each display's preferred mode. Use `hyprctl monitors`
to check outputs and save hardware-specific resolution and scaling in
Omarchy's display settings.

**Super+Alt+Return** opens a Sesh session for the current directory.
**F8** toggles the installed dictation backend selected in Omarchy.
Check the selection with `omarchy default dictation`.

### Optional Voxtype setup

The `voxtype` package selects the streaming Parakeet model. If you use
Voxtype, back up any installer-generated config, link the package and check
the available backend options with `voxtype setup --help`.

```sh
voxtype setup --download --model parakeet-unified-en-0.6b
sudo voxtype setup onnx --enable
systemctl --user restart voxtype
voxtype setup gpu --status
```

## Pi

Follow the [Pi Podman sandbox instructions](https://github.com/jbuckmccready/agent-docker-sandbox/tree/pi-docker-sandbox)
for sandbox setup and operation.

Install and test the extension dependencies from the locked npm workspace.
Run the tests in a local terminal so they can start subprocesses.

```sh
cd ~/dotfiles/pi/.pi/agent
mise exec -- npm ci
mise exec -- npm run check
mise exec -- npm test
```

The Fish wrapper uses `~/.pi/tmp`. On Omarchy, preserve the existing shared
`~/.pi/agent/AGENTS.md` link and skip generated dependencies when stowing Pi.

```sh
mkdir -p ~/.pi/tmp
cd ~/dotfiles
stow --simulate --verbose --no-folding --target="$HOME" --ignore='(^|/)(AGENTS\.md|node_modules)$' pi
stow --verbose --no-folding --target="$HOME" --ignore='(^|/)(AGENTS\.md|node_modules)$' pi
```

If Omarchy also provides `web_search`, add
`-~/.pi/agent/extensions/omarchy/extensions/web-search.ts` to the `extensions`
array in `~/.pi/agent/settings.json` to disable the duplicate tool. Select
`dark-catppuccin` for the bundled theme. Use `/login` in Pi to connect a provider.

### Updating Pi

Use npm directly to keep the seven-day release delay. For npm installs,
`pi update` passes `--min-release-age=0`, overriding the delay in
[.npmrc](npm/.npmrc). If you have linked `npm`, you can omit the explicit
`--min-release-age=7` flag.

```sh
npm install -g --ignore-scripts --min-release-age=7 @earendil-works/pi-coding-agent@latest
pi --version
```

## Native Windows

Run [setup-windows.ps1](setup-windows.ps1) from the checkout as your normal
user. Preview the install with `-Install -WhatIf`, then run `-Install` to
install missing applications and create directory junctions.

```powershell
.\setup-windows.ps1 -Install -WhatIf
.\setup-windows.ps1 -Install
```

Setup uses WinGet for Neovim and psmux. The psmux package also needs standalone
PowerShell 7 because the Microsoft Store alias can fail over SSH. Setup reuses
an existing standalone `pwsh.exe` on PATH or installs the latest stable
[PowerShell 7 ZIP](https://github.com/PowerShell/PowerShell/releases/latest)
in `%LOCALAPPDATA%\Programs\PowerShell\7`. It checks the SHA-256 digest and
Microsoft signature, then puts the standalone shell ahead of the Store alias
on your user PATH. The Store app stays installed. Update the ZIP build separately.
Check `where.exe pwsh` in a new SSH connection to verify the standalone path
appears first.

Omit `-Install` to create links only. Select one package with `-Package nvim`
or `-Package psmux`. The script keeps matching junctions and stops on conflicts.
Back up conflicting paths before retrying. Install language toolchains and
Neovim plugin prerequisites separately.

| Junction | Target in this checkout |
| --- | --- |
| `%LOCALAPPDATA%\nvim` | `nvim/.config/nvim` |
| `%USERPROFILE%\.config\psmux` | `psmux/.config/psmux` |

Open a fresh terminal and run `psmux.exe new -A -s dev`. The pane shortcuts
match [tmux](#tmux-and-sesh). **Ctrl+A** then **T** opens the psmux session
chooser. The setup script leaves terminal profiles and running sessions alone.

To send Shift+Enter as CSI-u in Windows Terminal, merge this action into
`settings.json`.

```json
{
  "command": { "action": "sendInput", "input": "\u001b[13;2u" },
  "keys": "shift+enter"
}
```

## Undo Stow links

Use the same target, packages and ignore options as the original installation.
Preview the removal before applying it.

```sh
cd ~/dotfiles
stow --simulate --delete --no-folding --target="$HOME" ghostty tmux
stow --delete --no-folding --target="$HOME" ghostty tmux
```

Check for newer local files before restoring your backups. Unstowing leaves
applications, downloaded plugins, caches and desktop defaults in place.
