{
  lib,
  liberation_ttf,
  makeFontsConf,
  nodejs,
  playwright-driver,
  playwright-test,
  stdenvNoCC,
}:

# Runs the Playwright tests of `src`. Other arguments go to `mkDerivation`, such
# as `pnpmDeps` or a `preBuild` that builds the app under test.
{
  # Browsers to provide, as arguments of `playwright-driver.browsers.override`.
  browsers ? { },
  env ? { },
  fonts ? [ liberation_ttf ],
  name ? "playwright",
  nativeBuildInputs ? [ ],
  playwrightFlags ? [ ],
  src,
  # The folder of the Playwright configuration, relative to `src`.
  testRoot ? ".",
  ...
}@args:

stdenvNoCC.mkDerivation (
  removeAttrs args [
    "browsers"
    "fonts"
    "playwrightFlags"
    "testRoot"
  ]
  // {
    inherit name src;
    __darwinAllowLocalNetworking = true;
    # A browser only works with the Playwright release it was built for, so the
    # release that the project installed gives way to the one from nixpkgs.
    buildPhase = ''
      runHook preBuild
      modules=${playwright-test}/lib/node_modules
      for package in @playwright/test playwright playwright-core; do
        find . -type d -path "*/node_modules/$package" -prune -print0 |
          while IFS= read -r -d "" installed; do
            rm -r "$installed"
            ln -s "$modules/$package" "$installed"
          done
      done
      cd ${lib.escapeShellArg testRoot}
      if [ ! -e node_modules/@playwright/test ]; then
        mkdir -p node_modules/@playwright
        ln -s "$modules/@playwright/test" node_modules/@playwright/test
      fi
      playwright test ${lib.escapeShellArgs playwrightFlags}
      runHook postBuild
    '';
    dontFixup = true;
    env = {
      CI = "1";
      FONTCONFIG_FILE = makeFontsConf { fontDirectories = fonts; };
      PLAYWRIGHT_BROWSERS_PATH = playwright-driver.browsers.override (
        {
          withChromium = false;
          withFirefox = false;
          withWebkit = false;
        }
        // browsers
      );
    }
    // env;
    installPhase = "touch $out";
    nativeBuildInputs = [
      nodejs
      playwright-test
    ]
    ++ nativeBuildInputs;
    preConfigure = ''
      export HOME="$TMPDIR"
      ${args.preConfigure or ""}
    '';
  }
)
