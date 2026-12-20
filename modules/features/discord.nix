_: {
  flake-file.inputs = {
    nixcord.url = "github:4evy/nixcord";
  };

  flake.modules.homeManager.discord =
    { inputs, ... }:
    {
      imports = [ inputs.nixcord.homeModules.nixcord ];

      programs.nixcord = {
        enable = true;
        goofcord = {
          enable = true;
          clientMod = "equicord";

          settings = {
            minimizeToTray = true;
          };
        };
        config = {
          frameless = true;

          enabledThemeLinks = [
            "https://raw.githubusercontent.com/refact0r/system24/refs/heads/main/theme/flavors/system24-catppuccin-mocha.theme.css"
          ];

          plugins = {
            hideMedia.enable = true;
            fakeNitro.enable = true;
          };
        };
      };
    };
}
