_:

{
  config,
  inputs,
  lib,
  ...
}:

with lib;

let
  cfg = config.devlib;
in
{
  config.perSystem =
    { config, ... }:
    mkMerge [
      (mkIf cfg.devenv.enable { devenv.modules = [ ../devenv/profiles/default.nix ]; })

      (mkIf cfg.git-hooks.enable {
        pre-commit.settings.hooks =
          if builtins.hasAttr cfg.git-hooks.shell config.devenv.shells then
            mapAttrs (
              _: hook:
              if hook.enable then
                removeAttrs hook [
                  "settings"
                  "raw"
                ]
              else
                mapAttrs (_: mkOptionDefault) (
                  removeAttrs hook [
                    "enable"
                    "raw"
                  ]
                )
            ) (config.devenv.shells.${cfg.git-hooks.shell}.git-hooks.hooks or { })
          else
            { };
      })

      (mkIf cfg.treefmt.enable {
        treefmt =
          if builtins.hasAttr cfg.treefmt.shell config.devenv.shells then
            config.devenv.shells.${cfg.treefmt.shell}.treefmt.config
          else
            { };
      })
    ];
  options.devlib = {
    devenv.enable = mkEnableOption "devenv" // {
      default = inputs.devenv != null;
    };
    git-hooks = {
      enable = mkEnableOption "git-hooks" // {
        default = inputs.git-hooks != null;
      };
      shell = mkOption {
        default = "default";
        description = "The shell package to use for git-hooks and treefmt";
        type = types.str;
      };
    };
    treefmt = {
      enable = mkEnableOption "Treefmt" // {
        default = inputs.treefmt-nix != null;
      };
      shell = mkOption {
        default = "default";
        description = "The shell package to use for treefmt";
        type = types.str;
      };
    };
  };
}
