# Infrastructure tooling: provisioning and deploying servers (e.g. hermes-vps).
# The same tools are in the devshell `base` and `doppler` sets.
_: {
  flake.modules.nixos.infra =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        opentofu
        ansible # ansible-core; nixpkgs puts the community collections (community.general) on its path
        doppler
        age
      ];
    };
}
