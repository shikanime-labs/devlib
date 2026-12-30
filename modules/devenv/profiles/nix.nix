{ pkgs, ... }:

let
  tomlFormat = pkgs.formats.toml { };

  pedantixConfigFile = tomlFormat.generate "pedantix.toml" {
    args.last = [ "..." ];
    attrs = {
      blank-lines = 0;
      blank-lines-mode = "all";
      first = [ "imports" ];
      flatten = true;
      merge = true;
    };
    formatter = "off";
    inherits.sort = true;
  };
in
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
        command = pkgs.writers.writeRustBin "nix-spacing" { } ''
          use std::{env, fs, io};

          fn main() -> io::Result<()> {
              for path in env::args().skip(1) {
                  let text = fs::read_to_string(&path)?;
                  let lines: Vec<&str> = text.split('\n').collect();
                  let mut out = Vec::new();
                  for (i, line) in lines.iter().enumerate() {
                      out.push(*line);
                      let next = lines.get(i + 1).copied().unwrap_or_default();
                      if line.starts_with(char::is_whitespace) || next.trim().is_empty() {
                          continue;
                      }
                      let before_let = line.starts_with("with ") && line.ends_with(';') && next == "let";
                      if line.ends_with(':') || before_let {
                          out.push("");
                      }
                  }
                  let out = out.join("\n");
                  if out != text {
                      fs::write(&path, out)?;
                  }
              }
              Ok(())
          }
        '';
        includes = [ "*.nix" ];
      };
      pedantix = {
        command = pkgs.pedantix;
        includes = [ "*.nix" ];
        options = [
          "--config"
          (toString pedantixConfigFile)
        ];
        priority = -1;
      };
    };
  };
}
