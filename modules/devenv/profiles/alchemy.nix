{
  imports = [ ./javascript.nix ];

  env.ALCHEMY_TELEMETRY_DISABLED = "1";

  gitignore.content = [ ".alchemy/" ];
}
