{ pkgs, lib, ... }:

with lib;

let
  inherit (pkgs) gitlint;

  gitlintArgs = cli.toGNUCommandLineShell { } {
    c = [
      "title-max-length.line-length=72"
      "title-must-not-contain-word.words=wip"
    ];
    contrib = "CC1";
    extra-path = "${../../../pkgs/gitlint-shikanime/src/gitlint_shikanime}";
    ignore-merge-commits = true;
    ignore-fixup-commits = true;
    ignore-squash-commits = true;
    ignore-revert-commits = true;
    msg-filename = true;
    staged = true;
  };
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    package = gitlint;
    entry = "${gitlint}/bin/gitlint ${gitlintArgs}";
  };
}
