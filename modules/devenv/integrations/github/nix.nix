{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.github.workflows.nix;

  yamlFormat = pkgs.formats.yaml { };
in
{
  options.github.workflows.nix = {
    enable = mkEnableOption "nix";

    cachix-name = mkOption {
      type = types.str;
      default = "shikanime-studio";
      description = ''
        Cachix cache the workflow reads and writes. Defaults the callers'
        cachix-name passed to the reusable nix workflow; the shell profile
        overrides it per cache.
      '';
    };

    cachix-public-key = mkOption {
      type = types.str;
      default = "shikanime-studio.cachix.org-1:KxV6aDFU81wzoR9u6pF1uq0dQbUuKbodOSP8/EJHXO0=";
      description = "Trusted public key for the cachix-name cache.";
    };

    settings = {
      checkout = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for checkout";
      };
      create-github-app-token = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for create-github-app-token";
      };
      direnv = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for direnv";
      };
      setup-checks-jobs = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for setup-checks-jobs";
      };
      setup-nix = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for setup-nix";
      };
      setup-packages-jobs = mkOption {
        type = types.submodule { freeformType = yamlFormat.type; };
        default = { };
        description = "Overrides for setup-packages-jobs";
      };
    };
  };

  config = mkMerge [
    (mkIf (cfg.enable && config.github.workflows.integration.enable) {
      github.settings.workflows.integration.jobs.nix."with"."cachix-name" = mkDefault cfg.cachix-name;
    })

    (mkIf (cfg.enable && config.github.workflows.release.enable) {
      github.settings.workflows.release.jobs.nix."with"."cachix-name" = mkDefault cfg.cachix-name;
    })
  ];
}
