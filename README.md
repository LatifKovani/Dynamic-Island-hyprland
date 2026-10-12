# Tide theme switcher

One pick in the island (Super+Ctrl+T) recolours Tide-island, Hyprland, kitty, tmux, hyprlock and neovim.

## How it fits together
`scripts/tide-theme` (Python, stdlib only) reads a palette from `themes/*.json`, then
- writes `~/.config/tide-theme/current.json` -> the island (TideTheme.qml) and neovim (lua/latif/theme.lua) watch it and recolour live
- writes `kitty/current-theme.conf` and signals kitty (SIGUSR1) to reload
- writes `tmux/theme.conf` and sources it in a running tmux
- writes `hypr/conf/theme.lua` (borders, shadow) and applies it with `hyprctl eval`
- writes `hypr/theme-hyprlock.conf` (lock screen colours, used on next lock)
- optionally sets the theme's wallpaper via awww, and runs `~/.config/tide-theme/hooks.d/*` for anything else (GTK, etc.)

## Install
1. Copy `island/*` into your Dynamic-Island-hyprland repo, `dotfiles/*` into your dotfiles, `nvim/*` into your neovim config (paths match the repos; these are full files).
2. Redeploy the island to `/usr/share/tide-island`, then run `./install.sh` (links `tide-theme` into ~/.local/bin and applies Nord once).
3. Reload Hyprland, restart quickshell, open nvim once so lazy installs the new colourscheme plugins.

## Use
- Super+Ctrl+T picker, Super+Ctrl+. / , next / previous
- `tide-theme list | apply <id> | next | prev | random`, `qs ipc -p /usr/share/tide-island call tide setTheme <id>`
- Add a theme: drop a JSON in `~/.config/tide-theme/themes/` (copy any file from `themes/`). `nvim.scheme` must be a key of `schemes` in lua/latif/theme.lua.
- Set `"wallpaper": "file.jpg"` in a theme to switch wallpaper with it (looked up in ~/Pictures/Wallpapers).
- Settings > Appearance has "Pill follows theme"; turn it off to keep your own pill colour.

## Known limits
- Control center, calendar and a few cards use `StyleTokens` from the IslandBackend module, which wasn't in the files, so they keep their old colours until that file is themed too.
- Hyprland borders are 0px in your config, so only shadow colour changes visibly. hyprglass tint is untouched.
- Untested on a real desktop: written and checked here with qmllint (syntax), a Lua parser and a sandbox run of the script only.
- Your Hyprland autostart still sets DuoDAy+2.jpg at login.
