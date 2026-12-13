# serpantinum-mods

A mod pack for [Serpantinum](https://github.com/ilyamiro/serpantinum), the Quickshell desktop for Hyprland.
It adds selectable designs for the bar, dock, launcher, Super menu, lock screen and on-screen display,
one-click desktop themes, an Alt+Tab switcher, a drop-down terminal and a reworked Settings window,
and it stays installed when Serpantinum updates itself.

![Desktop](docs/images/hero.jpg)

It is a pack of changes, not a fork: you install normal Serpantinum first, then this on top.
Every change can be switched off in Settings or removed with `./uninstall.sh`, which puts the
original Serpantinum files back exactly.

## Contents

- [What's in it](#whats-in-it)
- [Screenshots](#screenshots)
- [Install](#install)
- [Keys](#keys)
- [Updates](#updates)
- [Uninstall](#uninstall)
- [Troubleshooting](#troubleshooting)
- [How it works](#how-it-works)

## What's in it

| Part | What you get | Where to change it |
|---|---|---|
| **Super menu** | Tap Super on its own for a menu of tiles: Grid, Ring, Strip, Sidebar (with a now-playing card), Deck and Bento layouts; WASD or arrows, 1–9, Enter | Settings > Launcher > Super menu |
| **Launcher** | Classic plus Prism, Orbit, Carousel and Signal on one search engine: apps, Settings pages, open windows, files, maths, `>` commands, `?` web search | Settings > Launcher > Look |
| **Bar** | Classic, Islands, Rail, Glass, Ribbon and Neon | Settings > Bar > Look |
| **Dock** | Classic, Shelf, Bubbles, Minimal, Tiles and Neon | Settings > Dock > Look |
| **Lock screen** | Orbit: typed characters as beads on a ring, music, power (classic still selectable) | Settings > Lock > Look |
| **On-screen display** | Ring, Capsule and Line for volume and brightness | Settings > On-Screen Display > Look |
| **Island** | A live shape at the top (Pill, Notch, Orb) for notifications, music, volume, workspaces; a Deep focus timer | Settings > Island |
| **Desktop themes** | One click sets bar, dock, launcher, menu, lock and OSD together (Glass, Minimal, Zen, Neon…); save your own, undo | Settings > Theme > Desktop themes, or `serp-theme` |
| **Alt+Tab** | Window switcher with live previews; hold Alt, tap Tab, let go | Settings > Launcher > Super menu > Alt + Tab window switcher |
| **Drop-down terminal** | Slides down from the top on Super+\`; key, size, motion and auto-hide are settings | Settings > Drop-down terminal |
| **Settings window** | Restyled in the wallpaper accent, plus new pages: Desktop look, Windows, Tiling, Motion, Keyboard & mouse, Keybinds, Gaming, Default apps, Autostart, Fonts & cursors | Settings |
| **Notifications** | Serpent style (dark glass card, accent spine); notification centre with Do Not Disturb until a time | Settings > Notifications > Styles |
| **Panels** | System panel with labelled toggles; music panel EQ badge; Bluetooth names cleaned up; wallpaper picker Studio / Showcase / Compact layouts | the panels themselves |
| **Widgets** | Readability halo so desktop widgets stay legible on bright wallpapers; visualisers in the accent colour; lyrics widget empty states; music widgets stop listening to audio when a window covers them | Settings > Widgets |
| **Motion** | Theme and wallpaper colour changes cross-fade instead of cutting over | |

Everything follows the wallpaper accent, so a new wallpaper re-colours the whole desktop.

## Screenshots

Desktop themes on different wallpapers (Glass, Neon, Zen, and Floating with its Ring menu open):

| | |
|---|---|
| ![Glass](docs/images/preset-glass.jpg) | ![Neon](docs/images/preset-neon.jpg) |
| ![Zen](docs/images/preset-zen.jpg) | ![Floating with the Ring menu](docs/images/preset-floating-menu.jpg) |

### Super menu

| Grid | Ring | Strip |
|---|---|---|
| ![](docs/images/menu-grid.jpg) | ![](docs/images/menu-ring.jpg) | ![](docs/images/menu-strip.jpg) |
| **Sidebar** | **Deck** | **Bento** |
| ![](docs/images/menu-sidebar.jpg) | ![](docs/images/menu-deck.jpg) | ![](docs/images/menu-bento.jpg) |

### Launcher

| Classic | Prism | Orbit |
|---|---|---|
| ![](docs/images/launcher-classic.jpg) | ![](docs/images/launcher-prism.jpg) | ![](docs/images/launcher-orbit.jpg) |
| **Carousel** | **Signal** | |
| ![](docs/images/launcher-carousel.jpg) | ![](docs/images/launcher-signal.jpg) | |

### Bar and dock

| Classic | Islands | Rail | Glass | Ribbon | Neon |
|---|---|---|---|---|---|
| ![](docs/images/bar-classic.jpg) | ![](docs/images/bar-islands.jpg) | ![](docs/images/bar-rail.jpg) | ![](docs/images/bar-glass.jpg) | ![](docs/images/bar-ribbon.jpg) | ![](docs/images/bar-neon.jpg) |

| Dock | |
|---|---|
| Classic ![](docs/images/dock-classic.jpg) | Shelf ![](docs/images/dock-shelf.jpg) |
| Bubbles ![](docs/images/dock-bubbles.jpg) | Minimal ![](docs/images/dock-minimal.jpg) |
| Tiles ![](docs/images/dock-tiles.jpg) | Neon ![](docs/images/dock-neon.jpg) |

### Island and on-screen display

| Pill | Notch | Orb | Halo | Split |
|---|---|---|---|---|
| ![](docs/images/island-pill.jpg) | ![](docs/images/island-notch.jpg) | ![](docs/images/island-orb.jpg) | ![](docs/images/island-halo.jpg) | ![](docs/images/island-split.jpg) |

| Classic | Ring | Capsule | Line |
|---|---|---|---|
| ![](docs/images/osd-classic.jpg) | ![](docs/images/osd-ring.jpg) | ![](docs/images/osd-capsule.jpg) | ![](docs/images/osd-line.jpg) |

### Panels and Settings

| | |
|---|---|
| ![Music panel](docs/images/panel-music.jpg) | ![Wallpaper picker](docs/images/panel-wallpapers.jpg) |
| ![Settings > Desktop themes](docs/images/settings-themes.jpg) | ![Settings > Tiling](docs/images/settings-tiling.jpg) |
| ![Settings > Launcher](docs/images/settings-launcher.jpg) | ![Serpent notification](docs/images/notification.jpg) |

Wallpapers in the screenshots are not included.

## Install

You need:

- **Serpantinum**, installed and working in a Hyprland session (tested on 2.7.2 and 2.7.3).
- `git`, `python3`, and Quickshell's `qs` command (Serpantinum already needs these).
- Optional: `grim`, `slurp`, `wl-copy` (Screenshot tile), `playerctl` (music), `kitty` or `alacritty` (drop-down terminal).
- For Alt+Tab, your user in the `input` group, so the switcher can tell when Alt is let go:
  ```sh
  sudo usermod -aG input "$USER"   # then log out and back in
  ```

Then:

```sh
git clone https://github.com/jtoby932-glitch/serpantinum-mods.git
cd serpantinum-mods
./install.sh
```

The installer:

1. copies the pack to `~/.local/share/serpantinum-mods` (you can delete the clone afterwards);
2. applies the overlays to the active Serpantinum version;
3. installs the helper commands (`serp-settings`, `serp-theme`, `serp-hub`, `serp-dropterm`, …) to `~/.local/bin`;
4. installs the Super menu to `~/.config/quickshell/serp-hub`;
5. adds `config/serpantinum-look.lua` and `config/serpantinum-user.lua` to your Hyprland config and two `require` lines to `hyprland.lua`;
6. enables a small systemd user unit that re-applies the overlays after every Serpantinum update;
7. reloads Hyprland and the shell.

Anything it replaces is backed up first to `~/.local/share/serpantinum-mods/backup/<date>`.
Log out and back in once so the Super menu and border sync start with the session.

## Keys

| Keys | Does |
|---|---|
| Super (tap) | Super menu |
| Super + Alt + M | Display switcher (resolution, scale, position) |
| Alt + Tab / Alt + Shift + Tab | Switch windows |
| Super + \` | Drop-down terminal (Settings > Drop-down terminal to change the key) |
| Super + O | Deep focus timer on the island |
| Super + Shift + N | Notification centre |

Serpantinum's own keys are unchanged. Settings > Keybinds lists them all.

## Updates

When Serpantinum updates, it installs the new version next to the old one. The `serp-overlay.path` unit
notices and re-applies the pack:

- files Serpantinum didn't change get the pack's version;
- files it did change get a 3-way merge (like `git merge`), and you get a notification;
- if a merge conflicts, that one overlay is skipped (also notified) and the rest still apply.
  `serpantinum update rollback` goes back to the previous version, which still has everything.

Check at any time:

```sh
serp-overlay status
```

To update the pack itself: `git pull` in the clone, then `./install.sh` again.

## Uninstall

```sh
./uninstall.sh
```

It reverts every overlay (Serpantinum's own files come back byte for byte), removes the helper commands,
the Super menu and the Hyprland lines, and restores the backups from the first install.
Your choices in `~/.config/serp-settings` and `~/.config/serp-hub` are left in place.

## Troubleshooting

- **A look doesn't change.** Run `serp-overlay status`; every overlay should say `applied`.
  Then `serpantinum reload`.
- **Alt+Tab opens but doesn't switch on release.** You're not in the `input` group yet (see Install),
  or you haven't logged out since adding it.
- **Super does nothing.** `serp-hub start`, or run `qs -c serp-hub` in a terminal to see the error.
- **Something broke after a Serpantinum update.** `serp-overlay status` names the overlay;
  `serp-overlay revert NAME` turns just that one off. The log is `~/.local/state/serp-overlay/log`.

## How it works

```
overlay/
  serp-overlay            applies, merges and reverts overlays
  overlays/<name>/
    overlay.json          the files it changes or adds, with the upstream checksum each was made against
    base/                 the upstream file each change was made against (for 3-way merges)
    files/                the changed or added files
    variants/<sha>/       the same change made against another Serpantinum release, so each
                          supported release gets an exact copy instead of a merge
bin/                      helper commands
serp-hub/                 the Super menu, Alt+Tab switcher and display switcher (its own Quickshell config)
hypr/                     Hyprland Lua: looks, motion, keys, read from ~/.config/serp-settings/hypr.ini
systemd/                  re-applies overlays after Serpantinum updates
```

Serpantinum's files are hard links into its object store, so the overlay tool never writes them in place:
each file is replaced with an atomic rename.

Settings live in `~/.config/serp-settings/hypr.ini` (`look.*` keys); `serp-settings get` prints them all and
`serp-settings set KEY VALUE` changes one from a terminal, and `serp-theme list|apply NAME|save NAME|undo` handles desktop themes.

## Licence

Serpantinum is © its authors and licensed under the GNU AGPL v3. This pack modifies it and is released
under the same licence; see [LICENSE.md](LICENSE.md).
