#!/bin/sh
# Remove only this checkout's Dictation Glow plugin link.
set -eu

PLUGIN_ID=voiceglow
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
CONFIG_HOME=${XDG_CONFIG_HOME:-"$HOME/.config"}
PLUGINS_DIR=${SEKAIPOP_PLUGINS_DIR:-"$CONFIG_HOME/sekaipop/plugins"}
DEST="$PLUGINS_DIR/$PLUGIN_ID"

say() { printf '%s\n' "$*"; }
die() { say "Error: $*" >&2; exit 1; }

if [ -L "$DEST" ]; then
    CURRENT=$(readlink -f "$DEST" 2>/dev/null || true)
    [ "$CURRENT" = "$SCRIPT_DIR" ] || die "$DEST points to another checkout ($CURRENT); refusing to remove it."
    rm -- "$DEST"
    say 'Removed the Dictation Glow plugin link.'
elif [ -e "$DEST" ]; then
    die "$DEST is not a symlink. It may be an older copied installation; refusing to delete user files. Remove it manually after making a backup."
else
    say 'No Dictation Glow plugin link found.'
fi

if command -v qs >/dev/null 2>&1; then
    qs -c sekaipop ipc call plugins reload >/dev/null 2>&1 || true
fi

say ''
say 'Dictation Glow was uninstalled.'
say 'The existing settings are kept; no other SekaiPop plugins were changed.'
