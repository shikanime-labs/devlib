{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.buf;

  yamlFormat = pkgs.formats.yaml { };

  resolvePlugin =
    pluginCfg:
    if pluginCfg ? package then
      let
        exe = getExe pluginCfg.package;
      in
      (removeAttrs pluginCfg [
        "package"
        "plugin"
        "remote"
      ])
      // {
        local = exe;
      }
    else
      pluginCfg;

  template =
    if cfg.template ? plugins then
      cfg.template // { plugins = map resolvePlugin cfg.template.plugins; }
    else
      cfg.template;

  templateConfigFile = yamlFormat.generate "buf.gen.yaml" template;

  wrapped = pkgs.writeShellScriptBin "buf" "exec ${cfg.package}/bin/buf --template ${templateConfigFile} \"$@\"";
in
{
  config = mkIf cfg.enable {
    packages = [ cfg.package ];
    tasks."devlib:buf:generate" = {
      description = "Run buf generate with buf.gen.yaml";
      exec = ''
        ${getExe wrapped} generate
      '';
    };
    treefmt.config.programs.buf.enable = mkDefault true;
  };
  options.buf = {
    enable = mkEnableOption "Buf configuration generator";
    package = mkOption {
      default = pkgs.buf;
      description = "Buf CLI package to expose in the dev shell";
      type = types.package;
    };
    template = mkOption {
      default = {
        plugins = [ ];
        version = "v2";
      };
      description = "Contents of buf.gen.yaml";
      example = literalExpression ''
        {
          version = "v2";
          managed = { enabled = true; };
          plugins = [
            {
              # Remote plugin
              plugin = "buf.build/protocolbuffers/go";
              out = "gen/go";
            }
            {
              # Local plugin resolved from a Nix package
              package = pkgs.protoc-gen-go;
              out = "gen/go";
            }
          ];
        }
      '';
      type = types.submodule { freeformType = yamlFormat.type; };
    };
  };
}
