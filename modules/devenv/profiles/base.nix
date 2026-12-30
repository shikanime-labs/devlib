{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  jsonFormat = pkgs.formats.json { };

  configFile = jsonFormat.generate ".oxfmtrc.json" { printWidth = 80; };
in
{
  containers = mkForce { };

  imports = [ ./default.nix ];

  git-hooks.hooks.trufflehog.enable = true;

  gitignore = {
    enable = true;
    content = [ ".pre-commit-config.yaml" ];
  };

  treefmt = {
    enable = true;
    config = {
      programs = {
        autocorrect.enable = true;
        oxfmt.enable = true;
        ruff-format.enable = true;
        rumdl-check.enable = true;
        xmllint.enable = true;
      };
      settings = {
        formatter.oxfmt = {
          excludes = [ "*.md" ];
          includes = [ "*.toml" ];
          options = [
            "--config"
            (toString configFile)
          ];
        };
        global.excludes = [
          ".devenv/*"
          ".direnv/*"
          "*.assetsignore"
          "*.dockerignore"
          "*.gcloudignore"
          "*.gif"
          "*.ico"
          "*.jpg"
          "*.png"
          "*.txt"
          "*.webp"
        ];
      };
    };
  };

  # Formatter rewrites and the pre-commit run mutate the working copy
  # concurrently during cold shell entry, so pre-commit's dirty-tree check
  # blames whichever hook reports first. Serialize formatters ahead of the
  # hook runner to make the diff window deterministic.
  tasks."devenv:git-hooks:run".after = mkIf (config.treefmt.enable && config.git-hooks.enable) [
    "devenv:treefmt:run"
  ];
}
