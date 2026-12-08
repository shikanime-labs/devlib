{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (config.git-hooks) hooks rootSrc;

  lockFile = rootSrc + "/Cargo.lock";
in
{
  imports = [ ./base.nix ];

  git-hooks = {
    hooks.clippy = {
      enable = true;
    };

    settings.rust.check.cargoDeps = lib.mkIf (hooks.clippy.enable && builtins.pathExists lockFile) (
      lib.mkDefault (pkgs.rustPlatform.importCargoLock { inherit lockFile; })
    );
  };

  gitignore.templates = [ "gh:Rust" ];

  languages.rust.enable = true;

  treefmt.config.programs.rustfmt.enable = true;
}
