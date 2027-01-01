{
  callPackage,
  lib,
  nodejs,
  pnpm,
  stdenvNoCC,
}:

# Runs the Vitest tests of `src`, with the dependencies of its `pnpm-lock.yaml`.
# Other arguments go to `mkDerivation`.
let
  defaultPnpm = pnpm;
in
{
  env ? { },
  name ? "vitest",
  nativeBuildInputs ? [ ],
  # The release that the project installs with, when it isn't the newest.
  pnpm ? defaultPnpm,
  src,
  # The folder of the Vitest configuration, relative to `src`.
  testRoot ? ".",
  vitestFlags ? [ ],
  ...
}@args:

stdenvNoCC.mkDerivation (
  removeAttrs args [
    "pnpm"
    "testRoot"
    "vitestFlags"
  ]
  // {
    inherit name src;
    __darwinAllowLocalNetworking = true;
    buildPhase = ''
      runHook preBuild
      cd ${lib.escapeShellArg testRoot}
      pnpm exec vitest run ${lib.escapeShellArgs vitestFlags}
      runHook postBuild
    '';
    configurePhase = ''
      runHook preConfigure
      export HOME="$TMPDIR"
      node ${./serve-registry.mjs} ${
        callPackage ./registry.nix { } (src + "/pnpm-lock.yaml")
      } "$HOME/registry" &
      while [ ! -s "$HOME/registry" ]; do sleep 0.1; done
      pnpm_config_registry="$(<"$HOME/registry")"
      export pnpm_config_registry npm_config_registry="$pnpm_config_registry"
      pnpm install --frozen-lockfile --ignore-scripts --reporter=append-only
      kill %1
      runHook postConfigure
    '';
    dontFixup = true;
    env = {
      CI = "1";
      # The release of pnpm in `package.json` would have to be downloaded, and
      # the age of each dependency looked up. Pnpm 11 renamed its settings.
      npm_config_manage_package_manager_versions = "false";
      pnpm_config_pm_on_fail = "ignore";
      pnpm_config_trust_lockfile = "true";
    }
    // env;
    installPhase = "touch $out";
    nativeBuildInputs = [
      nodejs
      pnpm
    ]
    ++ nativeBuildInputs;
  }
)
