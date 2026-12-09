{
  lib,
  python3Packages,
  gitlint,
}:

python3Packages.buildPythonPackage {
  pname = "gitlint-shikanime";
  version = "0.1.0";
  pyproject = true;

  src = lib.cleanSource ./.;

  build-system = [ python3Packages.hatchling ];

  dependencies = [ gitlint ];

  nativeCheckInputs = [ python3Packages.pytestCheckHook ];
  pythonImportsCheck = [ "gitlint_shikanime" ];

  meta = {
    description = "gitlint rules enforcing the sks-commit envelope";
    license = lib.licenses.asl20;
  };
}
