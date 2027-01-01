{ callPackage }:

{
  kubeconform = callPackage ./kubeconform/package.nix { };
  playwright = callPackage ./playwright/package.nix { };
  vitest = callPackage ./vitest/package.nix { };
}
