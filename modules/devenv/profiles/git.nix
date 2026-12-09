{ pkgs, ... }:

let
  gitlint-sks = pkgs.callPackage ../../../pkgs/gitlint-sks/package.nix { };

  gitlint =
    pkgs.runCommand "gitlint-wrapped"
      {
        buildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "gitlint";
      }
      ''
        makeWrapper ${pkgs.gitlint}/bin/gitlint $out/bin/gitlint \
          --add-flags "--contrib CC1 --extra-path ${gitlint-sks.src}/src/gitlint_sks"
      '';
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    package = gitlint;
  };
}
