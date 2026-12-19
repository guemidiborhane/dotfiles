{ self, ... }: {
  flake.modules.homeManager.opencode =
    { user, ... }:
    {
      imports = [ self.modules.homeManager.agent-companions ];

      dex.dotfiles.".config/opencode" = {
        "opencode.json" = ./config/opencode.json;
        "oh-my-opencode-slim.json" = ./config/oh-my-opencode-slim.json;
        "cli.json" = ./config/cli.json;
        "AGENTS.md" = ./config/AGENTS.md;
      };
      dex.persist = {
        files = [ ".config/opencode/service.json" ];
        directories = [
          ".local/share/opencode"
          ".local/state/opencode"
          ".local/share/opentunnel"
        ];
      };
      programs.opencode.enable = user.features.ai.opencode or false;
    };
}
