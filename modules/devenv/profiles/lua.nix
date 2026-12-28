{
  imports = [ ./base.nix ];

  languages.lua.enable = true;

  treefmt.config.programs.stylua.enable = true;
}
