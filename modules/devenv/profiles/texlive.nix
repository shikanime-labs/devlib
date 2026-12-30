{ pkgs, ... }: {
  imports = [ ./base.nix ];
  git-hooks.hooks.chktex.enable = true;
  gitignore.templates = [ "repo:shikanime/gitignore/refs/heads/main/Latex.gitignore" ];
  languages.texlive = {
    base = pkgs.texliveFull;
    enable = true;
  };
  treefmt.config.programs.latexindent.enable = true;
}
