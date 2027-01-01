{
  description = "Development modules for devenv, Home Manager and flake-parts";
  inputs = {
    devenv = {
      inputs = {
        flake-parts.follows = "flake-parts";
        git-hooks.follows = "git-hooks";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:cachix/devenv";
    };
    flake-parts = {
      inputs.nixpkgs-lib.follows = "nixpkgs";
      url = "github:hercules-ci/flake-parts";
    };
    git-hooks = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:cachix/git-hooks.nix";
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    treefmt-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:numtide/treefmt-nix";
    };
  };
  nixConfig = {
    extra-substituters = [
      "https://cachix.cachix.org"
      "https://devenv.cachix.org"
      "https://shikanime-labs.cachix.org"
      "https://shikanime-studio.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "shikanime-labs.cachix.org-1:ZaVsINKHNJYGzOvNLqwQn3siqkGiFmHyZB5ywqUqpcU="
      "shikanime-studio.cachix.org-1:KxV6aDFU81wzoR9u6pF1uq0dQbUuKbodOSP8/EJHXO0="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };
  outputs =
    inputs@{
      devenv,
      flake-parts,
      git-hooks,
      self,
      treefmt-nix,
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
            alchemy = ./modules/devenv/profiles/alchemy.nix;
            default = self.devenvModule;
            docker = ./modules/devenv/profiles/docker.nix;
            elixir = ./modules/devenv/profiles/elixir.nix;
            git = ./modules/devenv/profiles/git.nix;
            go = ./modules/devenv/profiles/go.nix;
            javascript = ./modules/devenv/profiles/javascript.nix;
            lua = ./modules/devenv/profiles/lua.nix;
            nix = ./modules/devenv/profiles/nix.nix;
            ocaml = ./modules/devenv/profiles/ocaml.nix;
            opentofu = ./modules/devenv/profiles/opentofu.nix;
            python = ./modules/devenv/profiles/python.nix;
            rust = ./modules/devenv/profiles/rust.nix;
            shell = ./modules/devenv/profiles/shell.nix;
            skaffold = ./modules/devenv/profiles/skaffold.nix;
            texlive = ./modules/devenv/profiles/texlive.nix;
          };
          flakeModule = defaultFlakeModule;
          flakeModules = {
            default = defaultFlakeModule;
            treefmt = treefmtFlakeModule;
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
          templates.default = {
            description = "A simple direnv with remote flake";
            path = ./templates/default;
          };
        };
        perSystem = { config, pkgs, ... }: {
          checks = {
            gitlint-shikanime = config.packages.gitlint-shikanime;
          }
          // import ./pkgs/testers/tests.nix {
            inherit pkgs;
            inherit (config.legacyPackages) testers;
          };
          devenv.shells.default.imports = [
            self.devenvModules.git
            self.devenvModules.nix
            self.devenvModules.shell
          ];
          legacyPackages.testers = pkgs.callPackage ./pkgs/testers { };
          packages.gitlint-shikanime = pkgs.callPackage ./pkgs/gitlint-shikanime/package.nix { };
        };
        systems = [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
        ];
      }
    );
}
