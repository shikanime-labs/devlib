{ pkgs, ... }:

let
  gitlintRules = pkgs.runCommand "gitlint-sks-rules" { buildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir -p $out/share/gitlint
    cp ${./gitlint_rules.py} $out/share/gitlint/gitlint_rules.py
  '';

  gitlint =
    pkgs.runCommand "gitlint-wrapped"
      {
        buildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "gitlint";
      }
      ''
        makeWrapper ${pkgs.gitlint}/bin/gitlint $out/bin/gitlint \
          --add-flags "--contrib CC1 --extra-path ${gitlintRules}/share/gitlint"
      '';
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    package = gitlint;
  };
}
