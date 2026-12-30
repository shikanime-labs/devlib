{
  fetchFromGitHub,
  kubeconform,
  kustomize,
  lib,
  stdenvNoCC,
  writeShellApplication,
  yq-go,
}:

let
  crdSchemas = fetchFromGitHub {
    hash = "sha256-piYmmbYL7HSA3poZFeS2L8ZalOCYJ+ZbFltWAmcgm/4=";
    owner = "datreeio";
    repo = "CRDs-catalog";
    rev = "b2fda0af6c83ddb67f0f3190d0170c5daac622e6";
  };
  kubernetesSchemas = fetchFromGitHub {
    hash = "sha256-gXl+OWo+cywIDgFlKfFmEJO0U19df8f9rz8l7XossJ8=";
    owner = "yannh";
    repo = "kubernetes-json-schema";
    rev = "d1c4696e4196b30341bd6831f1eaead0585ce936";
    sparseCheckout = [ "master-standalone-strict" ];
  };
in

# Builds every kustomization under `src` and validates what comes out.
# Components are skipped, as only the overlays that use them can be built.
{
  # Paths left out, as `find -path` patterns relative to `src`.
  excludes ? [ ],
  # A resource without a schema passes, unless this is false.
  ignoreMissingSchemas ? true,
  name ? "kubeconform",
  # Schemas looked up before the Kubernetes and custom resource ones.
  schemaLocations ? [ ],
  src,
}:

let
  flags = [
    "-strict"
  ]
  ++ lib.optional ignoreMissingSchemas "-ignore-missing-schemas"
  ++
    lib.concatMap
      (location: [
        "-schema-location"
        location
      ])
      (
        schemaLocations
        ++ [
          "${kubernetesSchemas}/master-standalone-strict/{{.ResourceKind}}{{.KindSuffix}}.json"
          "${crdSchemas}/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"
        ]
      );
  validate = writeShellApplication {
    name = "validate";
    runtimeInputs = [
      kubeconform
      kustomize
      yq-go
    ];
    text = ''
      if [ "$(yq .kind "$1")" = Component ]; then
        exit
      fi
      dir="$(dirname "$1")"
      if ! output="$(kustomize build "$dir" 2>&1 >"$TMPDIR/$$.yaml")" ||
        ! output="$(kubeconform ${lib.escapeShellArgs flags} "$TMPDIR/$$.yaml" 2>&1)"; then
        printf '%s:\n%s\n' "$dir" "''${output//"$TMPDIR/$$.yaml - "/}"
        exit 1
      fi
    '';
  };
in

stdenvNoCC.mkDerivation {
  inherit name src;
  buildPhase = ''
    runHook preBuild
    find . '(' -name kustomization.yaml -o -name kustomization.yml -o -name Kustomization ')' ${
      lib.concatMapStringsSep " " (path: "-not -path ${lib.escapeShellArg "./${path}"}") excludes
    } -print0 >"$TMPDIR/kustomizations"
    if [ ! -s "$TMPDIR/kustomizations" ]; then
      echo "No kustomization to validate in ${name}" >&2
      exit 1
    fi
    xargs -0 -n 1 -P "$NIX_BUILD_CORES" ${lib.getExe validate} <"$TMPDIR/kustomizations" || exit 1
    runHook postBuild
  '';
  dontConfigure = true;
  dontFixup = true;
  installPhase = "touch $out";
}
