# Haimov's .dotfiles

My i3 desktop on Ubuntu: tiling windows, a slim bar, and one dark palette shared by the terminal, tmux and Neovim.

![Desktop with fastfetch, lazygit and Neovim tiled in i3, and polybar along the bottom](.github/screenshots/desktop.webp)

| Part | What I use |
|---|---|
| Window manager | [i3](i3/.config/i3/config) with gaps and picom |
| Bar | [polybar](polybar/.config/polybar), one per monitor |
| Launcher | [rofi](rofi/.config/rofi) |
| Terminal | [Ghostty](ghostty/.config/ghostty/config) with an animated cursor trail |
| Shell | [fish](fish/.config/fish/config.fish) with the [Tide](https://github.com/IlanCosman/tide) prompt, and [reef](https://github.com/ZStud/reef) for bash syntax |
| Multiplexer | [tmux](tmux/.tmux.conf), sessions survive a reboot |
| Editor | [Neovim](nvim/.config/nvim) on [LazyVim](https://www.lazyvim.org) |
| Git | [lazygit](lazygit/.config/lazygit/config.yml) and [delta](git/.gitconfig) |
| Night light | [gammastep](gammastep/.config/gammastep/config.ini), 16:00 to 05:00 |
| Colors | [Catppuccin Mocha](https://catppuccin.com) on `#11111b` in the terminal, Archcraft's yellow on `#191d27` for i3, the bar and rofi |

## Launcher and bar

rofi finds apps, commands and open windows. The bar shows workspaces, CPU, memory, free disk space, the song that's playing, volume, time and keyboard layout, plus the battery on laptops.

![rofi app launcher over a starry canyon wallpaper](.github/screenshots/rofi.webp)

## Neovim

Set up for Angular, C/C++, CSS, Django, Go, Python, Rust, SQL and TypeScript, among others.

![Neovim with the file explorer open and a documentation popup over Lua code](.github/screenshots/nvim-code.webp)

![Neovim home screen with shortcuts, recent files, projects and git status](.github/screenshots/nvim-home.webp)

## tmux and fish

![tmux with Neovim on the left, and health check output and a git log on the right](.github/screenshots/tmux.webp)

## Keys

`Super` is the Windows key.

| Keys | Action |
|---|---|
| `Super` `Enter` | Terminal |
| `Super` `D` | App launcher |
| `Super` `Shift` `D` | Search windows, apps and commands together |
| `Super` `H` `J` `K` `L` | Move focus (add `Shift` to move the window) |
| `Super` `1` … `0` | Go to workspace (add `Shift` to send the window there) |
| `Super` `F` | Fullscreen |
| `Super` `R` | Resize mode |
| `Super` `Shift` `Q` | Close window |
| `Super` `Shift` `G` | Night light on/off |
| `Super` `Ctrl` `L` | Lock screen |
| `Ctrl` `S` | tmux prefix |
| `Ctrl` `H` `J` `K` `L` | Move between tmux panes and Neovim splits |

## Install

For Debian and Ubuntu.

```bash
git clone https://github.com/Zikithezikit/.dotfiles ~/.dotfiles
cd ~/.dotfiles && bash ./install.sh      # add -v to see command output
```

It's safe to run again. Files that are in the way are renamed, never deleted. `./check.sh` tests the configs without changing anything.

You need to install two things yourself:

- Neovim 0.11 or newer, if your apt version is older.
- The Iosevka and Symbols fonts from [Nerd Fonts](https://www.nerdfonts.com/font-downloads), for the bar and rofi.

### Change these if you're not me

- **Git identity:** `git/.gitconfig` has my name, email and signing key. Change it before you commit anything.
- **GitHub user:** `gh/.config/gh/hosts.yml`
- **Monitors:** `DP-1` and `DVI-D-0` in `i3/.config/i3/config`
- **Keyboard layouts:** English and Hebrew (`us,il`), also in the i3 config
- **Weather city:** `@dracula-fixed-location` in `tmux/.tmux.conf`
- **Name on the Neovim home screen:** `nvim/.config/nvim/lua/plugins/dashboard.lua`
- **Wallpapers:** a random one from `~/Pictures/Wallpapers` every 2 minutes

Wallpaper in the screenshots: [Ameer Basheer on Unsplash](https://unsplash.com/photos/gV6taBJuBTk).
