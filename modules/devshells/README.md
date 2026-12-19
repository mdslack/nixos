# Dev Shells

Available dev shells on `x86_64-linux`:

- `default`, `go`, `rust`, `python`, `web`, `docs`, `nix`, `proto`, `full`

```bash
nix develop .#full
```

Hosts can install these tools permanently through `permanentDevShells` in
`modules/hosts/toggles.nix`. Enabled profiles include a C compiler, development
outputs, and pkg-config search paths. The `rust`, `python`, and `full` profiles
also configure the native runtime libraries used by the development shells.

The `rust` and `full` profiles include Wayland headers and libraries, the
`wayland-scanner` tool, and protocol XML files, with pkg-config paths available
in both development shells and the permanent host environment.

The Rust toolchain includes the `wasm32-unknown-unknown` target for browser
WebAssembly, plus `wasm-pack` and `wasm-bindgen-cli`, also installed globally on
hosts with the permanent `rust` or `full` profile. Projects still declare
`wasm-bindgen` as a Cargo dependency; `wasm-pack` obtains the matching bindings
generator when its version differs from the global CLI.

After rebuilding, start a new shell (or run `exec zsh`) before running project
commands such as `just test-rust` without a development shell. Shell startup
restores the pkg-config and native library paths even inside an older Herdr or
tmux session. Custom paths are preserved, and explicit Nix development shells
keep their own environment.
