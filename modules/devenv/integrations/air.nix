{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.air;

  settingsFormat = pkgs.formats.toml { };

  configFile = settingsFormat.generate "air.toml" cfg.settings;

  wrapped = pkgs.writeShellScriptBin "air" "exec ${cfg.package}/bin/air ${
    lib.optionalString (cfg.settings != { }) "\"-c ${configFile}\""
  } \"$@\"";
in
{
  config = mkIf cfg.enable { packages = [ wrapped ]; };
  options.air = {
    enable = mkEnableOption "Air live reload for Go applications";
    package = mkOption {
      default = pkgs.air;
      defaultText = literalExpression "pkgs.air";
      description = ''
        The Air package to use.
      '';
      type = types.package;
    };
    settings = mkOption {
      default = { };
      description = ''
        Air configuration settings.
      '';
      example = literalExpression ''
        {
          root = ".";
          build = {
            bin = "tmp/main";
            cmd = "go build -o tmp/main .";
            include = [ "**/*.go" "**/*.tpl" "**/*.tmpl" "**/*.html" ];
            exclude = [ "assets/**" "tmp/**" "vendor/**" ];
          };
          color = {
            main = "magenta";
            watcher = "cyan";
            build = "yellow";
            runner = "green";
          };
          log = {
            time = true;
          };
          misc = {
            clean_on_exit = true;
          };
        }
      '';
      type = types.submodule {
        freeformType = settingsFormat.type;
        options.tmp_dir = mkOption {
          default = config.env.DEVENV_STATE + "/air/tmp";
          description = ''
            The directory to store temporary files.
          '';
          readOnly = true;
          type = types.str;
        };
      };
    };
  };
}
