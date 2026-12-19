# Input

## Voxtype (voice dictation)

Voxtype is installed from the pinned `nixpkgs-unstable` input and runs as the
Home Manager user service `voxtype`. Its configuration is an out-of-store link
to `~/dotfiles/voxtype/config.toml`.

The package enables Vulkan GPU acceleration; the dictation config enables
short-recording context optimization for lower latency. This can affect
recognition accuracy; set `whisper.context_window_optimization = false` to keep
full-context decoding while retaining GPU acceleration.

In Niri, **Super+Ctrl+V** starts recording; press it again to stop, transcribe
offline with the English `base.en` model, and type the result into the focused
application (clipboard fallback if typing fails). A 300 ms delay lets shortcut
modifiers release first. Recording is capped at 60 seconds. Noctalia shows
recording, processing and completion notifications. To cancel a recording, run
`voxtype record cancel`. Automatic typing needs the live compositor to match the
rebuilt Niri; see `../wm/README.md`.

Models live in `~/.local/share/voxtype/models`. On a fresh install, download the
configured model before starting the service:

```bash
voxtype setup --download --model base.en
```
