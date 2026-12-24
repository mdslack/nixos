{ config, ... }:
{
  flake.modules.nixos.ai = {
    imports = [
      config.flake.modules.nixos.ai-codex
      config.flake.modules.nixos.ai-claude
      config.flake.modules.nixos.ai-antigravity
      config.flake.modules.nixos.ai-sculta
    ];
  };

  flake.modules.homeManager.ai = {
    imports = [
      config.flake.modules.homeManager.ai-codex
      config.flake.modules.homeManager.ai-hermes
    ];
  };
}
