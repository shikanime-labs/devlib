{ lib, pkgs, ... }:

with lib;

let

  yamlFormat = pkgs.formats.yaml { };
in
{
  options.github.workflows.release = {
    enable = mkEnableOption "release";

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
    };
  };
}
