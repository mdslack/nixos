{
  description = "NixOS Flake Parts Entry-point";

  # Inputs are pinned with tack: see .tack/pins.toml (sources) and
  # .tack/pins.lock.json (locked revisions). Update with `tack update`.
  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack { overrides = args.tackOverrides or { }; }) // {
        inherit self;
      };
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
