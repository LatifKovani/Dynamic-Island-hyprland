# Tide-island

A Dynamic Island-style desktop shell for **Hyprland** (Wayland), written in **QML** on top of [Quickshell](https://quickshell.org/) with a small C++ backend plugin (`IslandBackend`).

A small pill sits at the top of your screen and morphs into whatever you need: clock and calendar, music player, notifications, control center, app launcher, clipboard history, workspace overview, power menu and more. One colour theme drives the island, kitty, tmux, Hyprland, hyprlock and Neovim.

> **Fork notice:** this project started as a fork of [enhaoswen/Tide-island](https://github.com/enhaoswen/Tide-island). Full credit to enhaoswen for the original idea and base. Since then I have rewritten and extended large parts of it on my own, so it has grown into a different project that goes well beyond the original. See [What's different from the original](#whats-different-from-the-original).

---

## 🎬 Showcase

https://github.com/user-attachments/assets/e5482447-4237-48dc-b511-83404be3d4ea

## 📸 Screenshots

|                     Main Pill                      |                         Control Center                         |                    Settings                    |
| :------------------------------------------------: | :------------------------------------------------------------: | :--------------------------------------------: |
|    ![Main Pill](docs/screenshots/main-pill.png)    |     ![Control Center](docs/screenshots/control-center.png)     |   ![Settings](docs/screenshots/settings.png)   |
|                  **Theme Picker**                  |                     **Wallpaper Switcher**                     |                 **File Shelf**                 |
| ![Theme Picker](docs/screenshots/theme-picker.png) | ![Wallpaper Switcher](docs/screenshots/wallpaper-switcher.png) | ![File Shelf](docs/screenshots/file-shelf.png) |

| ------------------------------------------------------ | -------------------------------------------------------------- |
| **Main Pill** | **Wallpaper Switcher** |
| ![Main Pill](docs/screenshots/main-pill.png) | ![Wallpaper Switcher](docs/screenshots/wallpaper-switcher.png) |
| Control Center | Settings |
| ![Control Center](docs/screenshots/control-center.png) | ![Settings](docs/screenshots/settings.png) |
| **Theme picker** | **File shelf** |
| ![Theme picker](docs/screenshots/theme-picker.png) | ![File shelf](docs/screenshots/file-shelf.png) |

## ✨ Features

**The island**

- Resting pill with a status circle (battery ring + Wi-Fi state) and a music circle / player card
- Swipe the pill sideways for lyrics or custom info (volume, brightness)
- Hover the pill for the main view: system stats (CPU / memory / storage), clock, 5-day strip, mini player, timer, todo and "Up Next"
- Fully configurable hover delays, bounce animations, sizes and roundness
- Lock/unlock padlock animation (triggered from hyprlock)

**Panels**

- **Control Center**: Wi-Fi, Bluetooth, Focus (do not disturb), Battery (TLP profiles), Night Light (hyprsunset), Lock, Display and Sound sliders, notification history, weather chip. The layout is a grid you arrange in the settings window
  - **Display page**: per-monitor brightness (brightnessctl / ddcutil), scale, resolution and refresh rate
  - **Sound page**: output/input device switching, per-app volume (PipeWire)
- **Calendar**: month view with per-day notes saved to disk
- **Weather**: current conditions, metrics and a 3-day forecast (via wttr.in)
- **App launcher**: search, favourites, hidden apps
- **Clipboard history**: text, links, colours and images, with preview (cliphist)
- **Wallpaper picker** and **Theme picker** carousels
- **File shelf**: drop files onto the island to park them, drag them out later
- **Workspace overview**: drag windows between workspaces with live previews
- **Timer**: standard countdowns and Pomodoro with stats (today / streak / total)
- **Todo list**
- **Power menu**: lock, suspend, logout, reboot, shutdown
- **Polkit authentication** dialog inside the island
- **Notifications** shown in the island, with Do Not Disturb and history
- **Settings window** with search, per-page reset and remembered scroll position

---

## What's different from the original

Tide-island began from [enhaoswen's project](https://github.com/enhaoswen/Tide-island), but most of what you see here was added or redesigned by me:

- **Settings window** with search, a page per area, per-page reset and remembered scroll position, backed by a live-reloading `ui-settings.json`
- **Control Center grid editor**: drag, resize, add and remove controls, choose 5 to 9 columns, with undo
- **Display and Sound pages** inside the Control Center (per-monitor brightness, scale, resolution and refresh rate, device switching, per-app volume)
- **`tide-theme`**: one palette for the island, kitty, tmux, Hyprland, hyprlock, wallpaper and Neovim, with a theme picker in the island
- **Redesigned hover pill**: system stats, clickable day strip, mini player, timer, todo and "Up Next"
- **Timer and Pomodoro** with a timer pill and saved stats
- **Hover and motion tuning**: configurable delays, bounce, grow and recede animations, reduce-motion mode
- **Polkit authentication dialog** with a custom C++ agent
- **Clipboard history, file shelf, workspace overview, power menu and notification handling** reworked and integrated into the island
- Many bug fixes and structural changes across the QML and backend

Some small features (the calendar and weather look, for example) were adapted from the original, and are credited as such.

---

## Requirements

| Needed                                       | For                                                                 |
| -------------------------------------------- | ------------------------------------------------------------------- |
| Hyprland                                     | compositor (Lua config; `hyprctl eval` is used for runtime changes) |
| Quickshell                                   | runs the shell                                                      |
| Qt 6 (QtQuick, QtQuick.Shapes, LocalStorage) | UI                                                                  |
| Nerd Font (e.g. JetBrainsMono Nerd Font)     | icons                                                               |
| PipeWire + `wpctl`                           | volume and Sound page                                               |
| `brightnessctl`, optionally `ddcutil`        | brightness (internal / external monitors)                           |
| `cliphist`, `wl-clipboard`                   | clipboard history                                                   |
| `awww`                                       | wallpapers and theme wallpapers                                     |
| `hyprlock`                                   | lock screen                                                         |
| `hyprsunset`                                 | Night Light                                                         |
| `tlp`                                        | battery modes (optional)                                            |
| `cava`                                       | music visualizer (optional)                                         |
| `python3`                                    | theme tool and launcher scan                                        |
| `playerctl`-compatible MPRIS players         | media controls                                                      |

To build the backend plugin you also need CMake, a C++ compiler and the development packages for Qt 6 and `glib-2.0` / polkit.

---

## Build and install

```bash
git clone https://github.com/LatifKovani/Dynamic-Island-hyprland.git
cd Dynamic-Island-hyprland

mkdir -p build && cd build
cmake ..
make -j$(nproc)
sudo make install
```

The shell installs to `/usr/share/tide-island/`.

If you rebuild after a CMake change and things act strangely, do a clean configure:

```bash
rm -rf CMakeCache.txt CMakeFiles/ && cmake .. && make -j$(nproc) && sudo make install
```

## Run

```bash
quickshell -p /usr/share/tide-island
```

Restart it:

```bash
pkill -f tide-island && sleep 1 && tide-island
```

To start it with Hyprland, add it to your config, for example:

```lua
hl.exec_once("quickshell -p /usr/share/tide-island")
```

---

## Keybinds and IPC

Everything is controlled through Quickshell IPC. Call a function with:

```bash
qs ipc -p /usr/share/tide-island call tide <function>
```

Target `tide`:

| Function                                  | What it does                                   |
| ----------------------------------------- | ---------------------------------------------- |
| `toggleSettings`                          | open / close the settings window               |
| `toggleAppLauncher`                       | app launcher                                   |
| `toggleWallpaperPicker`                   | wallpaper picker                               |
| `toggleThemePicker`                       | theme picker                                   |
| `nextTheme` / `prevTheme`                 | cycle themes                                   |
| `setTheme <id>`                           | apply a theme by id                            |
| `toggleFileShelf`                         | file shelf                                     |
| `toggleClipboardHistory`                  | clipboard history                              |
| `togglePowerMenu`                         | power menu                                     |
| `toggleControlCenter`                     | control center                                 |
| `togglePlayer`                            | player card                                    |
| `toggleTodo`                              | todo list                                      |
| `togglePomodoro`                          | timer / Pomodoro                               |
| `showLyrics` / `showCustom` / `showClock` | switch the resting view                        |
| `showLockUnlock`                          | play the unlock animation (call from hyprlock) |

Target `overview`: `toggle`, `open`, `close`, `refreshWallpaperCache`.

Example Hyprland binds:

```lua
hl.bind("SUPER, SPACE", hl.dsp.exec_cmd("qs ipc -p /usr/share/tide-island call tide toggleAppLauncher"))
hl.bind("SUPER SHIFT, T", hl.dsp.exec_cmd("qs ipc -p /usr/share/tide-island call tide toggleThemePicker"))
hl.bind("SUPER, V", hl.dsp.exec_cmd("qs ipc -p /usr/share/tide-island call tide toggleClipboardHistory"))
```

Adjust the syntax to match your Hyprland config.

---

## Themes

`tide-theme` is one palette for every app. Applying a theme rewrites config for:

`island`, `kitty`, `tmux`, `hyprland`, `hyprlock`, `wallpaper` and custom `hooks`. Neovim follows `~/.config/tide-theme/current.json` on its own.

```bash
tide-theme list                    # show themes
tide-theme current                 # active theme id
tide-theme apply nord              # apply a theme everywhere
tide-theme next | prev | random    # cycle
tide-theme apply nord --only kitty,tmux
tide-theme apply nord --skip wallpaper
tide-theme import my.conf --id my-theme --name "My Theme" --nvim-scheme nord
```

Or use the theme picker in the island.

Built-in themes: Nord, Gruvbox Material (dark and light), Everforest, Rosé Pine, Kanagawa, Tokyo Night, Catppuccin Mocha, Dracula, Onecat, Ayu, GitHub Dark, Neonsun.

### Make your own

Copy `themes/TEMPLATE.json.example` to `~/.config/tide-theme/themes/my-theme.json` and edit it. Themes in your config folder win over built-in ones. Only the colours `bg, fg, accent, red, green, yellow, blue, magenta, cyan` are required, the rest are derived.

### Config files

| Path                                 | Purpose                                                                                               |
| ------------------------------------ | ----------------------------------------------------------------------------------------------------- |
| `~/.config/tide-theme/themes/*.json` | your themes                                                                                           |
| `~/.config/tide-theme/current.json`  | the applied theme (island and Neovim read it)                                                         |
| `~/.config/tide-theme/config.json`   | options: `apply_wallpaper`, `wallpaper_dir`, `wallpaper_transition`, `disabled_targets`, `background` |
| `~/.config/tide-theme/hooks.d/*`     | executables run after every apply (colours passed as `TIDE_COLOR_*` env vars)                         |
| `kitty/current-theme.conf`           | include from `kitty.conf`                                                                             |
| `tmux/theme.conf`                    | source from `tmux.conf`                                                                               |
| `hypr/conf/theme.lua`                | require from `hyprland.lua`                                                                           |
| `hypr/theme-hyprlock.conf`           | source from `hyprlock.conf`                                                                           |

By default one shared background colour (`#040405`) is used for all themes. Set `"background": null` in `config.json` to use each theme's own.

---

## Settings

Open with `toggleSettings`. Pages: Bar & Island, Clock & Date, Appearance, Motion, Launcher, Notifications, Control Center, Lock Screen and System.

Settings are stored in `~/.config/tide-island/ui-settings.json` and apply instantly, whether you change them in the window or edit the file by hand. Each page has a Reset button.

Other data:

| Path                                        | Purpose               |
| ------------------------------------------- | --------------------- |
| `~/.config/tide-island/ui-settings.json`    | UI settings           |
| `~/.config/tide-island/calendar-notes.json` | calendar notes        |
| `~/.config/tide-island/wallpaper-path`      | last wallpaper picked |
| `~/.cache/tide-island/cliphist-imgs/`       | clipboard image cache |

Wallpapers are read from `~/Pictures/Wallpapers`.

---

## Project layout

```
shell.qml                     entry point, IPC handlers, notifications
DynamicIslandWindow.qml       the island window and its state machine
Notifs.qml                    notification server singleton
qml/island/                   pill layers (clock, player, OSD, timer, todo, calendar, weather, launcher, ...)
qml/controlcenter/            control center, Display and Sound pages, grid layout (CcLayout.js)
qml/connectivity/             Wi-Fi and Bluetooth detail panels
qml/workspace/                workspace overview
qml/settings/                 settings window, pages and reusable controls
qml/theme/                    TideTheme / TideThemeService singletons, theme picker
qml/common/                   Hyprland dispatch helper, wallpaper thumbnail cache
scripts/                      tide-theme, cliphist-helper.sh, apply-wallpaper
themes/                       built-in palettes
assets/                       default artwork, optional timer-mascot.gif
```

Tip: drop a GIF or PNG at `assets/timer-mascot.gif` to get an animated mascot in the timer pill.

---

## Troubleshooting

- **Clipboard history is empty**: make sure `cliphist` and `wl-clipboard` are installed and that `scripts/cliphist-helper.sh` exists in your install.
- **Icons look like boxes**: install a Nerd Font.
- **Weather missing**: enable it in Settings > Control Center. It uses wttr.in, which is sometimes flaky, so it retries after 30 s.
- **Night Light does not start**: install `hyprsunset`.
- **Battery modes say TLP is not installed**: install `tlp`, or set `tlpPermissionMode` / `tlpSudoPassword` in `userconfig.json`.
- **Brightness slider shows n/a on an external monitor**: install `ddcutil` and enable DDC/CI on the monitor.
- **Overview shows the wrong wallpaper**: it asks `awww` for the current image; make sure `awww` is running.

---

## Credits

- Original project this was forked from: [enhaoswen/Tide-island](https://github.com/enhaoswen/Tide-island). Thanks for the foundation.
- Built with [Quickshell](https://quickshell.org/)
