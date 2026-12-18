# dotfiles

macOS dev environment: LazyVim + tmux + WezTerm + zsh (oh-my-zsh + p10k)

## Structure

```
dotfiles/
├── nvim/           # LazyVim config (~/.config/nvim)
├── tmux/           # tmux config (~/.tmux.conf) + link picker (~/.config/tmux/)
├── wezterm/        # WezTerm config (~/.wezterm.lua) + image paste helper (~/.config/wezterm/)
├── zsh/            # zshrc + zprofile + remote.zsh (st / sts)
├── Brewfile        # brew packages
└── install.sh      # symlink installer
```

## Quick Start

```bash
git clone git@github.com:diasm3/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

## What's Included

### Neovim (LazyVim)

- **Theme**: github_dark
- **Languages**: TypeScript, Python, Rust, Java, Kotlin, Go, SQL, Docker, Terraform, Helm
- **Extras**: Claude Code AI, yanky, dial, dadbod (DB UI), jinja LSP
- **Clipboard**: OSC 52 (works over SSH)
- **Root**: always uses `cwd`

### tmux

- **Prefix**: `Ctrl+a`
- **Split**: `|` horizontal, `-` vertical
- **Mouse**: enabled
- **Clipboard**: OSC 52 passthrough (SSH remote copy)
- **Scratch terminal**: `Ctrl+a t` (popup, session persists)
- **Link picker**: `Ctrl+a u` lists the links in the current pane (newest first, fzf)
  - At the Mac itself: `Enter` opens in the browser, `Ctrl+y` copies
  - Over ssh / mosh: `Enter` copies to the clipboard of the computer you are looking at (OSC 52)
  - Reads hidden OSC 8 links (Claude Code renders links this way), joins URLs wrapped at the pane edge, and asks nvim directly for nvim terminal panes
- **Hyperlinks**: OSC 8 links pass through to the outer terminal, so `Shift+click` opens them over ssh (mosh does not forward OSC 8)
- **Session restore**: tmux-resurrect + tmux-continuum (auto save every 15 min, restore on start)
- **256 color** + undercurl support

### WezTerm

- **Font**: FiraCode Nerd Font (fallback: D2Coding)
- **Font size**: 14
- **Cmd+click**: opens links even when tmux mouse mode is on
- **Ctrl+V in an ssh / mosh tab**: if the clipboard holds an image, uploads it to `/tmp/wezterm-clip/` on the remote Mac and types the path (handy for pasting screenshots to a remote Claude Code). Otherwise a normal `Ctrl+V`

### Remote Mac (zsh/remote.zsh)

- `st`: attach to a tmux session on the remote Mac over **mosh** (survives Wi-Fi changes and sleep)
- `sts`: same over **ssh** (reconnect by hand, but wrapped links open with `Shift+click`)
- Set the target in `~/.zshrc.local` (not tracked):

```bash
export DEV_HOST=studio     # Host alias in ~/.ssh/config, or user@host
export DEV_SESSION=main    # tmux session to attach (created if missing)
```

### Zsh

- **Framework**: Oh My Zsh
- **Theme**: Powerlevel10k
- **Plugins**: git, zsh-autosuggestions, zsh-syntax-highlighting, zsh-completions

## New Mac Setup

1. Run `install.sh` — installs brew, oh-my-zsh, plugins, symlinks everything
2. Open `nvim` — LazyVim auto-installs plugins
3. Run `p10k configure` — setup Powerlevel10k prompt
4. In tmux, press `Ctrl+a I` — install tmux plugins
5. Put machine-only values (hosts, session names, paths) in `~/.zshrc.local`
6. Restart terminal
