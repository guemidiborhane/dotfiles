_: {
  flake.modules.homeManager.agent-companions = { pkgs, ... }: {
    dex.persist.directories = [ ".agents" ];
    home.packages = with pkgs; [
      skills
      codegraph
    ];
  };
}
