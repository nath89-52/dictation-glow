#!/bin/sh
# Install or update Dictation Glow for SekaiPop.
set -eu

PLUGIN_ID=voiceglow
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
CONFIG_HOME=${XDG_CONFIG_HOME:-"$HOME/.config"}
PLUGINS_DIR=${SEKAIPOP_PLUGINS_DIR:-"$CONFIG_HOME/sekaipop/plugins"}
DEST="$PLUGINS_DIR/$PLUGIN_ID"

say() { printf '%s\n' "$*"; }
die() { say "Error: $*" >&2; exit 1; }

[ -n "${HOME:-}" ] || die 'HOME is not set.'
[ -f "$SCRIPT_DIR/plugin.json" ] || die 'plugin.json is missing. Run this script from the Dictation Glow repository.'
command -v qs >/dev/null 2>&1 || die 'Quickshell (qs) was not found. Install SekaiPop/Quickshell first.'

# Keep the existing plugin ID so stored settings remain compatible.
if [ -L "$DEST" ]; then
    CURRENT=$(readlink -f "$DEST" 2>/dev/null || true)
    [ "$CURRENT" = "$SCRIPT_DIR" ] || die "$DEST is already a symlink to another location ($CURRENT). Remove or move it manually first."
elif [ -e "$DEST" ]; then
    die "$DEST already exists and is not a symlink. Nothing was overwritten. Back it up or move it manually before installing."
fi

mkdir -p "$PLUGINS_DIR"
if [ ! -L "$DEST" ]; then
    ln -s "$SCRIPT_DIR" "$DEST" || die "Could not create plugin link at $DEST"
fi

say 'Reloading SekaiPop plugins...'
if ! qs -c sekaipop ipc call plugins reload; then
    say 'Warning: plugin reload failed. Restart SekaiPop or run: qs -c sekaipop ipc call plugins reload'
fi

say 'Enabling Dictation Glow in the bar...'
if ! qs -c sekaipop ipc call plugins bar "$PLUGIN_ID" on; then
    say 'The plugin is installed, but automatic bar activation failed.'
    say 'Enable Dictation Glow in SekaiPop settings > Bar, or run: qs -c sekaipop ipc call plugins bar voiceglow on'
fi

say ''
say 'Dictation Glow is installed/updated.'
say "Plugin link: $DEST"
say 'Existing plugin settings are preserved (plugin ID: voiceglow).'
say 'To update later: git pull, then run ./install.sh again.'
say 'To uninstall: run ./uninstall.sh from this repository.'
