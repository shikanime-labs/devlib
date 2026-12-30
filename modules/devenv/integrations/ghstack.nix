{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.ghstack;
in
{
  config = mkIf cfg.enable {
    packages = [ cfg.package ];
    tasks."devlib:ghstack:hooks:install" = {
      description = "Install ghstack pre-ghstack hook";
      exec =
        let
          hookScript = pkgs.writeScript "pre-ghstack" ''
            #!${pkgs.bashNonInteractive}/bin/bash

            ${getExe config.git-hooks.package} run --from-ref "$1" --to-ref "$2"
          '';
        in
        ''
          install -D -m 0755 ${hookScript} .git/hooks/pre-ghstack
        '';
    };
  };
  options.ghstack = {
    enable = mkEnableOption "ghstack";
    package = mkOption {
      default = pkgs.ghstack;
      description = "The ghstack package to use";
      type = types.package;
    };
  };
}
