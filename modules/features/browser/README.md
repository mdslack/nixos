# Browsers

## Terminal Browser

Browser-enabled modes install `terminal-browser` from the pinned Linux release
in `packages/terminal-browser.nix`. Run it in a terminal with Kitty graphics
support, such as Kitty or Ghostty:

```bash
terminal-browser open https://example.com
```

Build it separately with `nix build .#terminal-browser`. To upgrade, update the
version, URL, and SHA-256 hash in the package and rebuild.
