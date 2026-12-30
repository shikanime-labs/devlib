{ callPackage }:

{
  kubeconform = callPackage ./kubeconform/package.nix { };
  playwright = callPackage ./playwright/package.nix { };
}
