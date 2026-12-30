{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.sops;

  yamlFormat = pkgs.formats.yaml { };

  mkIndentOption =
    store:
    mkOption {
      default = 2;
      description = "Indentation of the ${store} files SOPS writes, equal to the formatter's";
      type = types.int;
    };
in
{
  options.sops = {
    enable = mkEnableOption "Sops configuration generator";

    package = mkOption {
      type = types.package;
      default = pkgs.sops;
      description = "Sops CLI package to expose in the dev shell";
    };

    settings = mkOption {
      type = types.submodule {
        freeformType = yamlFormat.type;
        options.stores = {
          json.indent = mkIndentOption "JSON";
          json_binary.indent = mkIndentOption "binary";
          yaml.indent = mkIndentOption "YAML";
        };
      };
      default = { };
      description = "SOPS YAML configuration passed via SOPS_CONFIG";
    };
  };

  config = mkIf cfg.enable {
    env = mkIf (cfg.settings ? creation_rules || cfg.settings ? destination_rules) {
      SOPS_CONFIG = yamlFormat.generate "sops.yaml" cfg.settings;
    };

    packages = [ cfg.package ];
  };
}
