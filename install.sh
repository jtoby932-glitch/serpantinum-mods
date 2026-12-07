#!/usr/bin/env bash
# serpantinum-mods installer. Run from the cloned repo: ./install.sh
# Applies the overlays on top of your Serpantinum install, adds the helper commands,
# the Super menu (serp-hub) and the Hyprland settings file. Undo with ./uninstall.sh.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/serpantinum-mods"
BIN="$HOME/.local/bin"
HYPR="$HOME/.config/hypr"
SERP="${XDG_DATA_HOME:-$HOME/.local/share}/serpantinum"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$DEST/backup/$STAMP"

say()  { printf '\033[1;35m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

# ---- checks ----
[ -f "$SERP/current/.manifest.json" ] || die "Serpantinum isn't installed (no $SERP/current). Install Serpantinum first."
for c in python3 git qs hyprctl; do command -v "$c" >/dev/null || die "missing command: $c"; done
[ -f "$HYPR/hyprland.lua" ] || die "no $HYPR/hyprland.lua: this pack needs Hyprland's Lua config (the one Serpantinum ships)."
for c in grim slurp wl-copy notify-send playerctl; do command -v "$c" >/dev/null || warn "optional command not found: $c"; done
id -nG | tr ' ' '\n' | grep -qx input || warn "you are not in the 'input' group: Alt+Tab can't tell when Alt is released. Fix: sudo usermod -aG input \$USER, then log out and in."

backup() { # backup PATH: copy an existing file/dir into the backup folder once
  local p="$1"; [ -e "$p" ] || return 0
  local rel="${p#$HOME/}"; mkdir -p "$BACKUP/$(dirname "$rel")"; cp -a "$p" "$BACKUP/$rel"
}

say "Installing to $DEST (backups of anything replaced go to $BACKUP)"
mkdir -p "$DEST" "$BIN"

# ---- overlay tool + overlays ----
rm -rf "$DEST/overlay"; cp -a "$REPO/overlay" "$DEST/overlay"
backup "$BIN/serp-overlay"; ln -sf "$DEST/overlay/serp-overlay" "$BIN/serp-overlay"; chmod +x "$DEST/overlay/serp-overlay"

# ---- helper commands ----
for f in "$REPO"/bin/*; do
  n="$(basename "$f")"; backup "$BIN/$n"; install -m 755 "$f" "$BIN/$n"; echo "$n" >> "$DEST/installed-bins"
done
sort -u -o "$DEST/installed-bins" "$DEST/installed-bins"

# ---- Super menu (serp-hub) ----
backup "$HOME/.config/quickshell/serp-hub"
mkdir -p "$HOME/.config/quickshell"; rm -rf "$HOME/.config/quickshell/serp-hub"
cp -a "$REPO/serp-hub/quickshell" "$HOME/.config/quickshell/serp-hub"
mkdir -p "$HOME/.config/serp-hub"
[ -f "$HOME/.config/serp-hub/menu.json" ] || cp "$REPO/serp-hub/config/menu.json" "$HOME/.config/serp-hub/menu.json"

# ---- Hyprland ----
mkdir -p "$HYPR/config"
for f in serpantinum-look.lua serpantinum-user.lua; do backup "$HYPR/config/$f"; cp "$REPO/hypr/$f" "$HYPR/config/$f"; done
backup "$HYPR/hyprland.lua"
python3 - "$HYPR/hyprland.lua" <<'PY'
import sys, re
p = sys.argv[1]; s = open(p).read()
want = ['require("config/serpantinum-look")', 'require("config/serpantinum-user")']
missing = [w for w in want if w not in s]
if missing:
    block = "".join(w + "   -- serpantinum-mods\n" for w in missing)
    m = re.search(r'^require\("config/keybinds"\).*$', s, re.M)
    s = s[:m.start()] + block + s[m.start():] if m else s.rstrip("\n") + "\n" + block
    import os
    t = p + ".serpmods.tmp"; open(t, "w").write(s); os.replace(t, p)
    print("added to hyprland.lua:", ", ".join(missing))
PY

# ---- keep overlays across Serpantinum updates ----
mkdir -p "$HOME/.config/systemd/user"
cp "$REPO"/systemd/serp-overlay.{path,service} "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable --now serp-overlay.path >/dev/null 2>&1 || warn "couldn't enable serp-overlay.path (overlays won't re-apply after updates by themselves)"

# ---- apply ----
say "Applying overlays to Serpantinum $(basename "$(readlink -f "$SERP/current")")"
if ! "$BIN/serp-overlay" apply; then
  warn "some overlays were refused (see above). The rest are applied; 'serp-overlay status' shows which."
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  say "Reloading"
  hyprctl reload >/dev/null 2>&1 || true
  command -v serpantinum >/dev/null && serpantinum reload >/dev/null 2>&1 || true
  "$BIN/serp-hub" restart >/dev/null 2>&1 || "$BIN/serp-hub" start >/dev/null 2>&1 || true
  "$BIN/serp-border-sync" >/dev/null 2>&1 &
  disown || true
fi
say "Done. Tap Super for the menu, Alt+Tab to switch windows, Super+\` for the drop-down terminal."
say "Pick looks in Settings (Bar / Dock / Launcher / Super menu / Lock / OSD / Island > Look) or Settings > Theme > Desktop themes."
