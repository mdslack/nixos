# Session: Noctalia Shell and Greeter

## Noctalia

Noctalia is pinned by tag in `.tack/pins.toml` and runs as the Home Manager
`noctalia.service`. Its baseline config is `~/dotfiles/noctalia/config.toml`
(an out-of-store link); GUI overrides live separately in
`~/.local/state/noctalia/settings.toml`. Niri bindings use `noctalia msg`.

See `~/dotfiles/noctalia/README.md` for configuration and migration notes.
Out-of-store dotfiles must be restored separately when rolling back NixOS.

## Noctalia Greeter

Used by the `umbriel-noctalia` mode. Home Manager links
`~/.config/noctalia-greeter/greeter.toml` to
`~/dotfiles/noctalia-greeter/greeter.toml`.

The greeter runs before login and cannot read a private user home, so system
activation and greetd startup deploy that config to
`/var/lib/noctalia-greeter/greeter.toml`, readable by the greeter without opening
the home directory. Rebuild to deploy greeter changes. No autologin or
passwordless appearance sync is enabled.
