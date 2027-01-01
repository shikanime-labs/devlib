{
  lib,
  linkFarm,
  stdenv,
}:

# The packages that a `pnpm-lock.yaml` names, laid out as npm's registry has
# them, for this kind of machine. The lock file has the hash of each, so there
# is none to write down here when a dependency changes.
lockFile:

let
  inherit (stdenv.hostPlatform.node) arch platform;

  # They stand between these two, with an empty line before each:
  #
  #   'name@version':
  #     resolution: {integrity: sha512-…}
  #     cpu: [x64]
  after = mark: text: lib.last (lib.splitString mark text);
  before = mark: text: lib.head (lib.splitString mark text);
  entries = lib.tail (
    lib.splitString "\n\n  " (before "\n\nsnapshots:\n" (after "\n\npackages:" (lib.readFile lockFile)))
  );

  packageOf =
    entry:
    let
      lines = lib.splitString "\n" entry;
      key = lib.replaceStrings [ "'" ] [ "" ] (lib.removeSuffix ":" (lib.head lines));
      parts = lib.match "(@?[^@]+)@(.+)" key;
      field = name: lib.findFirst (lib.hasPrefix "    ${name}: ") (throw "${key} has no ${name}") lines;
      # What it runs on, or null for anything.
      list =
        name:
        if lib.any (lib.hasPrefix "    ${name}: ") lines then
          lib.splitString ", " (before "]" (after "[" (field name)))
        else
          null;
      runs = name: own: list name == null || lib.elem own (list name);
      name = lib.elemAt parts 0;
      version = lib.elemAt parts 1;
      path = "${name}/-/${baseNameOf name}-${version}.tgz";
    in
    {
      needed = runs "os" platform && runs "cpu" arch && runs "libc" "glibc";
      value = {
        name = path;
        path = import <nix/fetchurl.nix> {
          hash = before "}" (before "," (after "{integrity: " (field "resolution")));
          name = lib.strings.sanitizeDerivationName (baseNameOf path);
          url = "https://registry.npmjs.org/${path}";
        };
      };
    };
in
linkFarm "npm-registry" (
  map ({ value, ... }: value) (lib.filter ({ needed, ... }: needed) (map packageOf entries))
)
