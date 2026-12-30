{
  config,
  lib,
  pkgs,
  ...
}:

let
  yamlFormat = pkgs.formats.yaml { };

  golangciLintConfigFile = yamlFormat.generate "golangci-lint.yaml" {
    formatters = {
      enable = [ "gci" ];
      settings.gci.sections = [
        "standard"
        "default"
        "localmodule"
      ];
    };
    linters = {
      enable = [
        "bodyclose"
        "dogsled"
        "dupl"
        "durationcheck"
        "exhaustive"
        "gocritic"
        "godot"
        "gomoddirectives"
        "goprintffuncname"
        "govet"
        "importas"
        "ineffassign"
        "makezero"
        "misspell"
        "nakedret"
        "nilerr"
        "noctx"
        "nolintlint"
        "prealloc"
        "predeclared"
        "revive"
        "rowserrcheck"
        "sqlclosecheck"
        "staticcheck"
        "tparallel"
        "unconvert"
        "unparam"
        "unused"
        "wastedassign"
        "whitespace"
      ];
      settings = {
        gocritic.enabled-tags = [
          "diagnostic"
          "experimental"
          "opinionated"
          "style"
        ];
        misspell.locale = "US";
      };
    };
    run.modules-download-mode = "vendor";
    version = 2;
  };

  golangciLintArgs = lib.cli.toGNUCommandLineShell { } { config = golangciLintConfigFile; };
in
{
  imports = [ ./base.nix ];
  git-hooks = {
    excludes = [ "^vendor/" ];
    hooks = {
      golangci-lint = {
        enable = true;
        entry =
          let
            script = pkgs.writeShellScript "precommit-golangci-lint" ''
              set -e
              for dir in $(echo "$@" | xargs -n1 dirname | sort -u); do
                ${config.git-hooks.hooks.golangci-lint.package}/bin/golangci-lint run ${golangciLintArgs} ./"$dir"
              done
            '';
          in
          builtins.toString script;
        excludes = [ "^vendor/" ];
        extraPackages = [ config.languages.go.package ];
      };
      gotest = {
        inherit (config.languages.go) package;
        enable = true;
      };
    };
  };
  gitignore = {
    content = [ "__debug_bin*" ];
    templates = [ "tt:go" ];
  };
  languages.go.enable = true;
  treefmt.config = {
    programs = {
      gofmt.enable = true;
      gofumpt.enable = true;
      goimports.enable = true;
      golines.enable = true;
    };
    settings.global.excludes = [ "vendor/*" ];
  };
}
