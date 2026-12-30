{
  age,
  gitMinimal,
  lib,
  pkgs,
  runCommand,
  treefmt,
}:

let
  shell = lib.evalModules {
    modules = [
      ../modules/devenv/integrations/sops.nix
      {
        options = {
          env = lib.mkOption { type = lib.types.attrsOf lib.types.package; };
          packages = lib.mkOption { type = lib.types.listOf lib.types.package; };
        };
        config.sops = {
          enable = true;
          settings.creation_rules = [
            {
              age = "@recipient@";
              path_regex = "secrets/host.enc.yaml";
            }
          ];
        };
      }
    ];
    specialArgs = { inherit pkgs; };
  };
in
runCommand "sops-check"
  {
    nativeBuildInputs = shell.config.packages ++ [
      age
      gitMinimal
      treefmt
    ];
  }
  ''
    export HOME=$PWD SOPS_AGE_KEY_FILE=$PWD/key.txt
    age-keygen -o key.txt
    substitute ${shell.config.env.SOPS_CONFIG} sops.yaml \
      --subst-var-by recipient "$(age-keygen -y key.txt)"
    export SOPS_CONFIG=$PWD/sops.yaml

    mkdir -p repo/secrets
    cd repo
    git init --quiet
    printf 'nested:\n  token: a\n' > secrets/host.enc.yaml
    sops encrypt --in-place secrets/host.enc.yaml
    sops set secrets/host.enc.yaml '["name"]' '"b"'
    treefmt --ci secrets/host.enc.yaml
    sops decrypt secrets/host.enc.yaml > /dev/null
    touch $out
  ''
