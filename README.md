# Devlib

Devlib is a collection of Nix flake modules that bootstrap a consistent,
reproducible developer experience using `devenv`, `git-hooks` and `treefmt`. It
provides declarative generators for common development workflows and config
files.

## What You Get

This flake exports:

- `devenvModule`: a module that enables all integrated generators (gitignore,
  GitHub workflows, sops, …)
- `devenvModules.<name>`: opinionated profiles you can compose in a
  `devenv.shell` (nix, javascript, rust, …)
- `homeModule` and `homeModules.<name>`: Home Manager modules for tooling and
  shell config
- `legacyPackages.<system>.testers`: functions that return flake checks, such as
  Kubeconform, Playwright and Vitest
- `flakeModule`: a flake-parts module that can expose `treefmt` and `pre-commit`
  from a chosen `devenv.shell`

## Quick Start (Devenv)

Add devlib to your flake and import one or more `devenv` profiles.

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    devenv = {
      url = "github:cachix/devenv";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    devlib = {
      url = "github:shikanime-labs/devlib";
      inputs = {
        devenv.follows = "devenv";
        flake-parts.follows = "flake-parts";
        nixpkgs.follows = "nixpkgs";
      };
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.devenv.flakeModule
      ];

      perSystem = _: {
        devenv.shells.default.imports = [
          inputs.devlib.devenvModules.git
          inputs.devlib.devenvModules.nix
          inputs.devlib.devenvModules.shell
        ];
      };

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    };
}
```

- Start a shell: `nix develop`
- If using `direnv`, allow the environment: `direnv allow`

## Using Devenv Modules

### Profiles

Profiles are composable `devenv` modules exported under `devenvModules.<name>`.
Most profiles import a shared base that enables formatting, Git hooks, and
generators (gitignore, GitHub workflows, …).

Available profiles:

- `devenvModules.alchemy`
- `devenvModules.docker`
- `devenvModules.elixir`
- `devenvModules.git`
- `devenvModules.go`
- `devenvModules.javascript`
- `devenvModules.lua`
- `devenvModules.nix`
- `devenvModules.ocaml`
- `devenvModules.opentofu`
- `devenvModules.python`
- `devenvModules.rust`
- `devenvModules.shell`
- `devenvModules.texlive`
- `devenvModules.yaml`

There are also preconfigured shells:

- `devenvModules.shikanime`
- `devenvModules.shikanime-studio`

### Enabling Generators

Enable module features under your shell configuration. Example enabling GitHub
workflow generation:

```nix
{
  devenv.shells.default = {
    imports = [ inputs.devlib.devenvModules.nix ];

    github = {
      enable = true;
      workflows = {
        commands.enable = true;
        cleanup.enable = true;
        integration.enable = true;
        release.enable = true;
      };
    };
  };
}
```

When `github.enable = true`, devlib exposes a task that writes generated YAML
files to `.github/workflows`:

```bash
devenv tasks run devlib:github:workflows:install
```

## Flake Module

Use the flake module to route formatting and Git hooks settings from a chosen
`devenv.shell` into top-level `treefmt` and `pre-commit` outputs.

- Add the module to imports: `inputs.devlib.flakeModule`.
- Configure `devlib` options to select the source shell and enable features.

Example:

```nix
{
  inputs = {
    devenv.url = "github:cachix/devenv";
    devlib.url = "github:shikanime-labs/devlib";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks.url = "github:cachix/git-hooks.nix";
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.devenv.flakeModule
        inputs.devlib.flakeModule
        inputs.git-hooks.flakeModule
        inputs.treefmt-nix.flakeModule
      ];

      perSystem = _: {
        devlib = {
          devenv.enable = true;
          git-hooks = {
            enable = true;
            shell = "default";
          };
          treefmt = {
            enable = true;
            shell = "default";
          };
        };
      };

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    };
}
```

### Hook Precedence

Hooks enabled in the shell are mirrored into `pre-commit.settings.hooks`, so
`nix flake check` runs what the shell runs. Top-level definitions add to that
mirror:

- A new hook name is added as is.
- A hook the shell leaves disabled is mirrored as defaults: enabling or
  configuring it at the top level works, and `entry` follows its `settings`.
- A hook the shell enables keeps the shell's values. Redefining one of its
  attributes at the top level fails with a conflicting definition; wrap it in
  `lib.mkForce` to change the check only.

Only `hooks` is mirrored. Other `git-hooks` options (`excludes`,
`default_stages`, …) must be repeated under `pre-commit.settings` to apply to
the check.

## Testers

`legacyPackages.<system>.testers` holds functions that return a flake check, for
tools that need more than one command to run without network. They complement
`pkgs.testers` of nixpkgs, which already has `runNixOSTest`, `lycheeLinkCheck`,
`shellcheck` and others.

```nix
perSystem = { inputs', ... }: let
  inherit (inputs'.devlib.legacyPackages) testers;
in {
  checks = {
    kubeconform = testers.kubeconform { src = ./.; };
    playwright = testers.playwright { src = ./.; };
    vitest = testers.vitest { src = ./.; };
  };
};
```

### `testers.kubeconform`

Builds every kustomization under `src`, and validates the result strictly
against pinned schemas of Kubernetes and of the
[CRDs catalog](https://github.com/datreeio/CRDs-catalog).

- `excludes`: paths to leave out, as `find -path` patterns, such as
  `"*/kubevirt/*"`. Kustomizations that load a URL need this.
- `ignoreMissingSchemas`: accept resources without a schema. Defaults to `true`.
- `schemaLocations`: more schemas, looked up first.

### `testers.playwright`

Runs `playwright test` with the browsers and the Playwright release of nixpkgs,
which replaces the release in `node_modules`. Other arguments go to
`mkDerivation`.

- `browsers`: browsers besides headless Chromium, such as
  `{ withFirefox = true; }`.
- `fonts`: fonts the browsers can use. Defaults to Liberation.
- `playwrightFlags`: arguments of `playwright test`.
- `testRoot`: folder of the Playwright configuration, for a monorepo.

A pnpm project also passes its dependencies:

```nix
testers.playwright {
  nativeBuildInputs = [
    pkgs.pnpm_10
    pkgs.pnpmConfigHook
  ];
  pnpmDeps = pkgs.fetchPnpmDeps {
    inherit src;
    fetcherVersion = 5;
    hash = "";
    pname = "website";
    pnpm = pkgs.pnpm_10;
    version = "0";
  };
  inherit src;
  testRoot = "apps/docs";
}
```

### `testers.vitest`

Runs `vitest run` in a pnpm project, with the dependencies that its
`pnpm-lock.yaml` names. The lock file holds their hashes, so there is none to
update when a dependency changes. Install scripts don't run. Other arguments go
to `mkDerivation`.

- `pnpm`: the release of pnpm, such as `pkgs.pnpm_10`. Defaults to the newest.
- `testRoot`: folder of the Vitest configuration, for a monorepo.
- `vitestFlags`: arguments of `vitest run`.

## Home Manager

Use Home Manager modules from `homeModules.<name>`.

```nix
{
  imports = [
    inputs.devlib.homeModules.default
    inputs.devlib.homeModules.vcs
    inputs.devlib.homeModules.nix
  ];
}
```

## Templates

- Initialize a project: `nix flake init -t github:shikanime-labs/devlib#default`
- Use a minimal remote direnv setup:
  `nix flake init -t github:shikanime-labs/devlib#remote`
