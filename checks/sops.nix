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
              path_regex = "secrets/host.enc.*";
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
    printf 'token=a\n\n\nclient-secret=b' > secrets/host.enc.env
    printf 'name =\n[nested]\ntoken = a\n' > secrets/host.enc.ini
    sops encrypt --in-place secrets/host.enc.env
    sops encrypt --in-place secrets/host.enc.ini
    treefmt --ci secrets/host.enc.yaml
    treefmt --no-cache secrets
    for file in secrets/*; do
      sops decrypt "$file" > /dev/null
    done
    touch $out
  ''
