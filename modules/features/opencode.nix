{ self, ... }: {
  flake.modules.homeManager.opencode =
    { user, ... }:
    {
      imports = [ self.modules.homeManager.agent-companions ];

      dex.persist.directories = [
        ".config/opencode"
        ".local/share/opencode"
        ".local/state/opencode"
        ".local/share/opentunnel"
      ];
      programs.opencode = {
        enable = user.features.ai.opencode or false;
        cli = {
          keybinds.leader = "ctrl+b";
          theme.name = "dracula";
          session = {
            sidebar = "hide";
            thinking = "show";
            verbosity = "medium";
          };
        };
      };
    };
}
