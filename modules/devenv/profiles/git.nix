{ pkgs, ... }:

let
  gitlint =
    pkgs.runCommand "gitlint-wrapped"
      {
        buildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "gitlint";
      }
      ''
        makeWrapper ${pkgs.gitlint}/bin/gitlint $out/bin/gitlint \
          --add-flags "--contrib CC1" \
          --add-flags "-c title-match-regex.regex='^(?!(?:feat|fix|chore|docs|style|refactor|perf|test|revert|ci|build)(?:\([^)]*\))?!?:)[A-Z]'"
      '';
in
{
  imports = [ ./base.nix ];

  git-hooks.hooks.gitlint = {
    enable = true;
    package = gitlint;
  };
}
