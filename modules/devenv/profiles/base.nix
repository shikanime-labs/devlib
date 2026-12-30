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

  textFiles = "(\\.(cfg|conf|config|editorconfig|ini|j2)|CODEOWNERS)$";
in
{
  imports = [ ./default.nix ];
  containers = mkForce { };
  git-hooks.hooks = {
    end-of-file-fixer = {
      enable = true;
      files = textFiles;
    };
    trim-trailing-whitespace = {
      enable = true;
      files = textFiles;
    };
    trufflehog.enable = true;
  };
  gitignore = {
    content = [ ".pre-commit-config.yaml" ];
    enable = true;
  };
  # Formatter rewrites and the pre-commit run mutate the working copy
  # concurrently during cold shell entry, so pre-commit's dirty-tree check
  # blames whichever hook reports first. Serialize formatters ahead of the
  # hook runner to make the diff window deterministic.
  tasks."devenv:git-hooks:run".after = mkIf (config.treefmt.enable && config.git-hooks.enable) [
    "devenv:treefmt:run"
  ];
  treefmt = {
    config = {
      programs = {
        autocorrect.enable = true;
        oxfmt.enable = true;
        ruff-format.enable = true;
        rumdl-check.enable = true;
        xmllint.enable = true;
      };
      settings = {
        formatter = {
          dotenv-linter = {
            command = pkgs.dotenv-linter;
            includes = [ "*.env" ];
            options = [
              "fix"
              "--no-backup"
            ]
            ++
              concatMap
                (check: [
                  "--ignore-checks"
                  check
                ])
                [
                  "DuplicatedKey"
                  "IncorrectDelimiter"
                  "KeyWithoutValue"
                  "LeadingCharacter"
                  "LowercaseKey"
                  "QuoteCharacter"
                  "SpaceCharacter"
                  "SubstitutionKey"
                  "TrailingWhitespace"
                  "UnorderedKey"
                  "ValueWithoutQuotes"
                ];
          };
          oxfmt = {
            excludes = [ "*.md" ];
            includes = [ "*.toml" ];
            options = [
              "--config"
              (toString configFile)
            ];
          };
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
    enable = true;
  };
}
