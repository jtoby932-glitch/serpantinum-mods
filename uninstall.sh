#!/usr/bin/env bash
# serpantinum-mods uninstaller: reverts the overlays and puts back what install.sh replaced.
set -uo pipefail
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/serpantinum-mods"
BIN="$HOME/.local/bin"
say() { printf '\033[1;35m::\033[0m %s\n' "$*"; }
[ -d "$DEST" ] || { echo "serpantinum-mods isn't installed."; exit 0; }

systemctl --user disable --now serp-overlay.path >/dev/null 2>&1
rm -f "$HOME/.config/systemd/user/serp-overlay."{path,service}; systemctl --user daemon-reload

say "Reverting overlays"
for o in $(ls "$DEST/overlay/overlays" | sort -r); do "$DEST/overlay/serp-overlay" revert "$o" || true; done

say "Removing helper commands"
qs -c serp-hub kill >/dev/null 2>&1 || true
while read -r n; do rm -f "$BIN/$n"; done < "$DEST/installed-bins"
rm -f "$BIN/serp-overlay"
rm -rf "$HOME/.config/quickshell/serp-hub"
rm -f "$HOME/.config/hypr/config/serpantinum-user.lua" "$HOME/.config/hypr/config/serpantinum-look.lua"
sed -i '/-- serpantinum-mods$/d' "$HOME/.config/hypr/hyprland.lua"

FIRST="$(ls -1 "$DEST/backup" 2>/dev/null | sort | head -1)"
if [ -n "$FIRST" ]; then
  say "Restoring files from before the first install ($FIRST)"
  cp -a "$DEST/backup/$FIRST/." "$HOME/"
fi
rm -rf "$DEST"
say "Removed. Your settings in ~/.config/serp-settings and ~/.config/serp-hub were left in place."
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && { hyprctl reload >/dev/null 2>&1; command -v serpantinum >/dev/null && serpantinum reload >/dev/null 2>&1; }
