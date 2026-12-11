{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.github;
  yamlFormat = pkgs.formats.yaml { };

  # Canonical workflow bodies live in shikanime-labs/template. Unpinned-main
  # fetch is the established org pattern (cf. gitignore.templates).
  templates = builtins.fetchTree "github:shikanime-labs/template/refs/heads/main";

  canonicalWorkflows = [
    "integration"
    "javascript"
    "nix"
    "release"
  ];

  # Importing YAML is an IFD (yaml2json derivation); devenv already IFDs.
  importYAML =
    file:
    builtins.fromJSON (
      builtins.readFile (
        pkgs.runCommand "workflow-json" { } ''
          ${pkgs.yaml2json}/bin/yaml2json < ${file} > $out
        ''
      )
    );

  # Canonical workflows render the template body with the knob overrides from
  # github.settings.workflows.<name> merged on top; anything else (skaffold)
  # keeps generating its body straight from the attrset.
  configFiles =
    listToAttrs (
      map (name: {
        inherit name;
        value = yamlFormat.generate "${name}.yaml" (
          recursiveUpdate (importYAML "${templates}/.github/workflows/${name}.yaml") (
            cfg.settings.workflows.${name} or { }
          )
        );
      }) (filter (name: cfg.workflows.${name}.enable) canonicalWorkflows)
    )
    // mapAttrs (
      name: workflow: yamlFormat.generate "${name}.yaml" (removeAttrs workflow [ "actions" ])
    ) (removeAttrs cfg.settings.workflows canonicalWorkflows);

  zizmorConfigFile = yamlFormat.generate "zizmor.yml" {
    # TODO: Refactor file generation pipeline to avoid GitHub rate limit using
    # zizmor with pinact
    rules = {
      artipacked.disable = true;
      secrets-outside-env.disable = true;
      unpinned-uses.disable = true;
      # The repo-tracked Commands workflow runs slash commands on
      # issue_comment; zizmor has no allowlist for that trigger, so
      # exempt the workflow file rather than disabling the audit.
      dangerous-triggers.ignore = [ "commands.yaml" ];
    };
  };
in
{
  imports = [
    ./github/javascript.nix
    ./github/integration.nix
    ./github/nix.nix
    ./github/release.nix
    ./github/skaffold.nix
  ];

  options.github = {
    enable = mkEnableOption "generation of GitHub Actions workflow files";

    package = mkOption {
      type = types.package;
      default = pkgs.gh;
      description = "Package to use for GitHub Actions";
    };

    settings = {
      global = {
        workflows = mkOption {
          description = "Global configuration merged into all workflows";
          type = types.submodule {
            options.actions = mkOption {
              type = types.attrsOf (types.submodule { freeformType = yamlFormat.type; });
              default = { };
              description = "Global actions configuration";
            };
          };
          default = { };
        };
      };
      workflows = mkOption {
        description = "Workflows configuration";
        type = types.attrsOf yamlFormat.type;
        default = { };
      };
    };
  };

  config = mkIf cfg.enable {
    packages = [ cfg.package ];

    tasks."devlib:github:workflows:install" = {
      description = "Install GitHub Actions workflow files";
      exec = concatStringsSep "\n" (
        mapAttrsToList (name: workflow: ''
          mkdir -p "${config.env.DEVENV_ROOT}/.github/workflows"
          cat ${workflow} > "${config.env.DEVENV_ROOT}/.github/workflows/${name}.yaml"
        '') configFiles
      );
    };

    treefmt.config.programs = {
      zizmor = {
        enable = true;
        includes = [
          ".github/workflows/*.yml"
          ".github/workflows/*.yaml"
          ".github/actions/**/*.yml"
          ".github/actions/**/*.yaml"
          "**/action.yml"
          "**/action.yaml"
        ];
      };
    };

    treefmt.config.settings.formatter.zizmor.options = [
      "--config"
      "${zizmorConfigFile}"
    ];
  };
}
