{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  gitlintShikanime = pkgs.callPackage ../../../pkgs/gitlint-shikanime/package.nix { };

  gitlintArgs = cli.toGNUCommandLineShell { } {
    contrib = "CC1";
    extra-path = "${gitlintShikanime.src}/src/gitlint_shikanime";
  };
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    entry = "${config.git-hooks.hooks.gitlint.package}/bin/gitlint ${gitlintArgs} --staged --msg-filename";
  };
}
