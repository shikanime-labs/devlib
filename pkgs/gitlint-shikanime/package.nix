{
  gitlint,
  lib,
  python3Packages,
}:

python3Packages.buildPythonPackage {
  build-system = [ python3Packages.hatchling ];
  dependencies = [ gitlint ];
  meta = {
    description = "gitlint rules enforcing the sks-commit envelope";
    license = lib.licenses.asl20;
  };
  nativeCheckInputs = [ python3Packages.pytestCheckHook ];
  pname = "gitlint-shikanime";
  pyproject = true;
  pythonImportsCheck = [ "gitlint_shikanime" ];
  src = lib.cleanSource ./.;
  version = "0.1.0";
}
