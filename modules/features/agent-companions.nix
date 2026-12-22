_: {
  flake.modules.homeManager.agent-companions = { pkgs, ... }: {
    dex.persist.directories = [
      ".agents"
      ".codegraph"
    ];
    home.packages = with pkgs; [
      skills
      codegraph
    ];

    programs.mcp = {
      enable = true;
      servers = {
        playwright = {
          type = "local";
          command = "${pkgs.playwright-mcp}/bin/playwright-mcp";
          args = [
            "--headless"
            "--isolated"
          ];
        };

        codegraph = {
          type = "local";
          command = "${pkgs.codegraph}/bin/codegraph";
          args = [
            "serve"
            "--mcp"
          ];
        };
      };
    };
  };
}
