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

  configFile = yamlFormat.generate "sops.yaml" cfg.settings;

  wrapped = pkgs.writeShellScriptBin "sops" "exec ${cfg.package}/bin/sops ${
    lib.optionalString (cfg.settings != { }) "\"--config ${configFile}\""
  } \"$@\"";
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
      type = types.submodule { freeformType = yamlFormat.type; };
      default = { };
      description = "SOPS YAML configuration passed via --config";
    };
  };

  config = mkIf cfg.enable { packages = [ wrapped ]; };
}
