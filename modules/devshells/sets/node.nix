_: {
  perSystem =
    {
      config,
      ...
    }:
    {
      dev.shellSets.node = with config._module.args.pkgs; [
        # `nodejs` is a symlink wrapper of these parts that warns whenever its
        # build attributes are read (lib.closePropagation does, for the
        # pkg-config path in modules/features/default.nix). Same commands:
        # node, npm, npx, corepack.
        nodejs-slim
        nodejs-slim.npm
        nodejs-slim.corepack
        eslint
      ];
    };
}
