{ pkgs, ... }:

{
  imports = [ ./base.nix ];
  git-hooks.hooks.flake-checker.enable = true;
  gitignore.templates = [ "repo:shikanime-labs/gitignore/refs/heads/main/Devenv.gitignore" ];
  languages.nix.enable = true;
  treefmt.config = {
    programs = {
      deadnix.enable = true;
      nixfmt = {
        enable = true;
        strict = true;
      };
      statix.enable = true;
    };
    settings.formatter = {
      nix-spacing = {
        command = pkgs.writers.writePython3Bin "nix-spacing" { } ''
          import sys

          for path in sys.argv[1:]:
              text = open(path).read()
              lines = text.split("\n")
              out = []
              for i, line in enumerate(lines):
                  out.append(line)
                  nxt = lines[i + 1] if i + 1 < len(lines) else ""
                  if not line or line[0].isspace() or not nxt.strip():
                      continue
                  if line.endswith(":"):
                      out.append("")
                  elif line.startswith("with ") and line.endswith(";") and nxt == "let":
                      out.append("")
              if "\n".join(out) != text:
                  open(path, "w").write("\n".join(out))
        '';
        includes = [ "*.nix" ];
      };
      nix-structure = {
        command = pkgs.callPackage ../../../pkgs/nix-structure/package.nix { };
        includes = [ "*.nix" ];
      };
    };
  };
}
