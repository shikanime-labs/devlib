{
  inputs = {
    devenv = {
      url = "github:cachix/devenv";
      inputs = {
        flake-parts.follows = "flake-parts";
        git-hooks.follows = "git-hooks";
        nixpkgs.follows = "nixpkgs";
      };
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-substituters = [
      "https://cachix.cachix.org"
      "https://devenv.cachix.org"
      "https://shikanime.cachix.org"
      "https://shikanime-studio.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "shikanime.cachix.org-1:OrpjVTH6RzYf2R97IqcTWdLRejF6+XbpFNNZJxKG8Ts="
      "shikanime-studio.cachix.org-1:KxV6aDFU81wzoR9u6pF1uq0dQbUuKbodOSP8/EJHXO0="
    ];
  };

  outputs =
    inputs@{
      devenv,
      flake-parts,
      git-hooks,
      treefmt-nix,
      self,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      { flake-parts-lib, ... }:
      with flake-parts-lib;
      let
        defaultFlakeModule = importApply ./modules/flake/default.nix { };
      in
      {
        imports = [
          defaultFlakeModule
          devenv.flakeModule
          flake-parts.flakeModules.easyOverlay
          git-hooks.flakeModule
          treefmt-nix.flakeModule
        ];

        flake = {
          devenvModule = ./modules/devenv/profiles/default.nix;
          devenvModules = {
            default = self.devenvModule;
            docker = ./modules/devenv/profiles/docker.nix;
            elixir = ./modules/devenv/profiles/elixir.nix;
            git = ./modules/devenv/profiles/git.nix;
            go = ./modules/devenv/profiles/go.nix;
            javascript = ./modules/devenv/profiles/javascript.nix;
            nix = ./modules/devenv/profiles/nix.nix;
            ocaml = ./modules/devenv/profiles/ocaml.nix;
            opentofu = ./modules/devenv/profiles/opentofu.nix;
            python = ./modules/devenv/profiles/python.nix;
            rust = ./modules/devenv/profiles/rust.nix;
            skaffold = ./modules/devenv/profiles/skaffold.nix;
            shell = ./modules/devenv/profiles/shell.nix;
            shikanime = ./modules/devenv/shells/shikanime.nix;
            shikanime-studio = ./modules/devenv/shells/shikanime-studio.nix;
            texlive = ./modules/devenv/profiles/texlive.nix;
          };

          homeModule = ./modules/home/default.nix;
          homeModules = {
            default = self.homeModule;
            docker = ./modules/home/docker.nix;
            elixir = ./modules/home/elixir.nix;
            go = ./modules/home/go.nix;
            javascript = ./modules/home/javascript.nix;
            k8s = ./modules/home/k8s.nix;
            nix = ./modules/home/nix.nix;
            python = ./modules/home/python.nix;
            rust = ./modules/home/rust.nix;
            shell = ./modules/home/shell.nix;
            typst = ./modules/home/typst.nix;
            unix = ./modules/home/unix.nix;
            vcs = ./modules/home/vcs.nix;
            yaml = ./modules/home/formats.nix;
          };

          flakeModule = defaultFlakeModule;
          flakeModules = {
            default = defaultFlakeModule;
            treefmt = treefmtFlakeModule;
          };

          templates = {
            default = {
              path = ./templates/default;
              description = "A simple direnv with remote flake";
            };
          };
        };

        perSystem =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            repo = builtins.head config.pre-commit.settings.rawConfig.repos;
            hookIds = map (hook: hook.id) repo.hooks;
            failures = lib.concatLists [
              (lib.optional (!builtins.elem "top-level-hook" hookIds) "custom top-level hook missing")
              (lib.optional (!builtins.elem "deadnix" hookIds) "shell-disabled hook not enabled")
              (lib.optional (
                !lib.hasInfix "--hidden" config.pre-commit.settings.hooks.deadnix.entry
              ) "top-level settings ignored")
            ];
          in
          {
            packages.gitlint-shikanime = pkgs.callPackage ./pkgs/gitlint-shikanime/package.nix { };

            pre-commit.settings.hooks = {
              deadnix = {
                enable = true;
                formatter = false;
                settings.hidden = true;
                stages = [ "manual" ];
              };
              top-level-hook = {
                enable = true;
                entry = "true";
                formatter = false;
                stages = [ "manual" ];
              };
            };

            checks = {
              gitlint-shikanime = config.packages.gitlint-shikanime;
              pre-commit-settings = pkgs.runCommand "pre-commit-settings" { } (
                lib.optionalString (failures != [ ]) ''
                  echo '${lib.concatStringsSep "; " failures}' >&2
                  exit 1
                ''
                + "touch $out"
              );
            };

            devenv.shells.default = {
              imports = [
                self.devenvModules.git
                self.devenvModules.nix
                self.devenvModules.shell
                self.devenvModules.shikanime-studio
              ];
            };
          };

        systems = [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
        ];
      }
    );
}
