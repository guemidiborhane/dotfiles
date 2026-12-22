{ self, ... }: {
  flake.modules.homeManager.opencode =
    { user, pkgs, ... }:
    {
      imports = [ self.modules.homeManager.agent-companions ];

      dex.dotfiles.".config/opencode/oh-my-opencode-slim.json" = ./oh-my-opencode-slim.json;
      dex.persist = {
        directories = [
          ".config/opencode"
          ".local/share/opencode"
          ".local/state/opencode"
          ".local/share/opentunnel"
        ];
      };

      programs.opencode = {
        enable = user.features.ai.opencode or false;
        web.enable = true;
        web.extraArgs = [
          "--hostname"
          "0.0.0.0"
        ];
        enableMcpIntegration = true;
        cli = {
          keybinds.leader = "alt+b";
          theme.name = "dracula";
          session = {
            sidebar = "auto";
            thinking = "show";
            verbosity = "medium";
          };
        };

        settings = {
          lsp = true;
          plugins = [
            "@dietrichgebert/ponytail"
            "oh-my-opencode-slim"
            {
              package = "@omniroute/opencode-plugin-v2@0.1.1";
              options = {
                providerId = "omniroute";
                baseURL = "http://127.0.0.1:20128";
              };
            }
          ];
        };
      };
    };
}
