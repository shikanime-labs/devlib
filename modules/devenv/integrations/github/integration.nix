{ lib, ... }:

with lib;
{
  options.github.workflows.integration = {
    enable = mkEnableOption "integration workflow";
  };
}
