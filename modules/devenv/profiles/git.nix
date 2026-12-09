{ pkgs, ... }:

let
  gitlint-shikanime = pkgs.callPackage ../../../pkgs/gitlint-shikanime/package.nix { };

  gitlint-entry = ''
    ${pkgs.gitlint}/bin/gitlint \
      --contrib CC1 \
      --extra-path ${gitlint-shikanime.src}/src/gitlint_shikanime \
      --title-max-length 72 \
      --title-must-not-contain-word wip \
      --ignore-merge-commits --ignore-fixup-commits --ignore-squash-commits --ignore-revert-commits \
      --staged --msg-filename
  '';
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    package = pkgs.gitlint;
    entry = gitlint-entry;
  };
}
