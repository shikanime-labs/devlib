{ pkgs, testers }:

let
  # The tester has to fail, and to say why.
  rejects =
    message: drv:
    pkgs.testers.testBuildFailure' {
      inherit drv;
      expectedBuilderLogEntries = [ message ];
    };
in
{
  testers-kubeconform = testers.kubeconform { src = ./kubeconform/tests/valid; };
  testers-kubeconform-rejects = rejects "additional properties 'values' not allowed" (
    testers.kubeconform { src = ./kubeconform/tests/invalid; }
  );
  testers-playwright = testers.playwright {
    playwrightFlags = [ "--grep-invert=@broken" ];
    src = ./playwright/tests;
  };
  testers-playwright-rejects = rejects "1 failed" (
    testers.playwright {
      playwrightFlags = [ "--grep=@broken" ];
      src = ./playwright/tests;
    }
  );
  testers-vitest = testers.vitest {
    src = ./vitest/tests;
    vitestFlags = [ "--testNamePattern=^(?!.*@broken)" ];
  };
  testers-vitest-rejects = rejects "1 failed" (
    testers.vitest {
      src = ./vitest/tests;
      vitestFlags = [ "--testNamePattern=@broken" ];
    }
  );
}
