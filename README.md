# Dictation Glow (SekaiPop plugin) 0.3.1

A soft, animated glow that appears while **hyprwhspr** is listening and reacts to microphone activity. It runs as a click-through overlay on each screen.

# AI assistance disclosure: 
This project was developed with the assistance of AI tools. AI-generated code and suggestions may contain errors or limitations, so they should be reviewed and tested before being used or modified. AI assistance does not replace human judgment or responsibility for the project.

## Effects

- **Outline** — a diffuse, softly blurred ring around the screen edges.
- **Bottom glow** — overlapping blurred colour clouds rising from the bottom edge.
- Smooth fade-in/fade-out and voice-reactive animation.
- Three colour modes: classic Gemini colours, the SekaiPop theme palette, or four custom colours.
- A preview toggle to test the animation without recording.

## Settings

| Setting | Purpose |
|---|---|
| Style | Outline or Bottom glow |
| Outline thickness | Width of the source ring (Outline only) |
| Outline corner radius | Match rounded screen corners (Outline only) |
| Colours | Gemini, SekaiPop theme, or Custom |
| Custom colour 1–4 | Four hexadecimal colours used in Custom mode |
| Voice sensitivity | How strongly the effect reacts to microphone level |
| Bottom glow height | Height of the overlay (Bottom glow only) |
| Test animation | Shows a simulated voice level without recording |

## How it works

Dictation Glow reads the runtime files written by hyprwhspr in `$XDG_RUNTIME_DIR/hyprwhspr/`:

- `recording_status` — indicates whether a recording is active.
- `audio_level` — microphone level from `0.000` to `1.000`.

The plugin polls these files and displays a transparent, click-through Quickshell overlay. It does not record audio itself.

## Install or update

```sh
git clone https://github.com/nath89-52/dictation-glow.git
cd dictation-glow
./install.sh
```

The installer creates a symlink at `~/.config/sekaipop/plugins/voiceglow`, reloads SekaiPop plugins, and tries to enable the bar entry. It refuses to overwrite an existing plugin directory or a symlink that points to another checkout.

To update:

```sh
git pull
./install.sh
```

To uninstall, run `./uninstall.sh` from this repository. It removes only the symlink created by this checkout and reloads SekaiPop. Existing plugin settings are kept.

### Custom plugin directory

If your SekaiPop plugins directory is not the default location, set `SEKAIPOP_PLUGINS_DIR` before running the installer or uninstaller:

```sh
SEKAIPOP_PLUGINS_DIR="$HOME/.config/sekaipop/plugins" ./install.sh
```

## Compatibility note

The internal plugin ID remains `voiceglow` to preserve existing SekaiPop settings. The displayed plugin and bar name is **Dictation Glow**.
