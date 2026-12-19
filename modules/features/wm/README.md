# Window Managers

## Niri

Niri tracks upstream `main` (see `.tack/pins.toml`) for the virtual-input
rewrite and its fcitx5/wtype fixes. A system switch does not replace the running
compositor: log out and back in after rebuilding. `niri msg version` compares
the live compositor with the CLI.

## Umbriel

The `umbriel-noctalia` mode is a separate desktop profile using Umbriel, the
Noctalia shell, and Noctalia Greeter. The Niri and Hyprland profiles remain
available. To try it without replacing the live desktop, prepare it for the next
boot:

```bash
sudo nixos-rebuild boot --flake ~/nixos#meerkat-umbriel-noctalia
```

Reboot when ready, then select **Umbriel** on the login screen.

Its scrolling layout uses Ghostty for Super+T/Return, Super+V for floating, and
Super+Ctrl+V for Voxtype. The bindings mirror the Niri dotfiles where Umbriel
provides equivalent actions; the four unmatched operations are documented beside
the keybind table. The BenQ RD280U monitor identity uses 150% scale at its
preferred native resolution.

Home Manager links `~/.config/umbriel/config.toml` out of the store to
`~/dotfiles/umbriel/config.toml`. Umbriel reloads valid config edits live.

Umbriel and its portal are pinned together using the upstream cached revision
and its own nixpkgs lock; the profile enables the project's signed Cachix cache.
