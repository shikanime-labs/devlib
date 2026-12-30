{
  lib,
  python3Packages,
  tree-sitter-grammars,
}:

python3Packages.buildPythonApplication {
  build-system = [ python3Packages.hatchling ];
  dependencies = [ python3Packages.tree-sitter ];
  makeWrapperArgs = [
    "--set"
    "NIX_STRUCTURE_GRAMMAR"
    "${tree-sitter-grammars.tree-sitter-nix}/parser"
  ];
  meta = {
    description = "Formatter that puts Nix attribute sets in one canonical structure";
    license = lib.licenses.asl20;
    mainProgram = "nix-structure";
  };
  nativeCheckInputs = [ python3Packages.pytestCheckHook ];
  pname = "nix-structure";
  preCheck = "export NIX_STRUCTURE_GRAMMAR=${tree-sitter-grammars.tree-sitter-nix}/parser";
  pyproject = true;
  pythonImportsCheck = [ "nix_structure" ];
  src = lib.cleanSource ./.;
  version = "0.1.0";
}
