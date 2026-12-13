{ self, ... }:
{
  flake-file.inputs.noctalia = {
    url = "github:noctalia-dev/noctalia-shell/cachix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.caches.noctalia-shell = {
    url = "https://noctalia.cachix.org";
    key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
  };

  flake.modules.homeManager.noctalia =
    {
      inputs,
      lib,
      config,
      hardware,
      pkgs,
      ...
    }:
    let
      inherit (self.helpers) read utils;

      tomlConfig = read.toml ./config.toml;
      plugins = read.toml ./plugins.toml;
      bars = read.toml ./bars.toml;
      widgets = read.toml ./widgets.toml;

      mkGroup =
        id: group:
        {
          inherit id;

          enabled = true;
          opacity = 0;
          padding = 0;
          radius = 3;
        }
        // removeAttrs group [ "tray_variant" ];

      trayGroups = lib.mapAttrs' (
        name: group:
        lib.nameValuePair "${name}_tray" (
          group
          // {
            accordion = true;
            accordion_direction = group.tray_dir or "end";
          }
        )
      ) (lib.filterAttrs (_: group: group.tray_variant or false) widgets.group);

      groups = lib.mapAttrs mkGroup (widgets.group // trayGroups);

      mkBar =
        bar:
        let
          resolve =
            modules:
            lib.filter (m: m != null) (
              map (
                raw:
                let
                  parts = lib.splitString ":" raw;
                  isGroup = lib.head parts == "group";
                  idLen = if isGroup then 2 else 1;
                  moduleId = lib.concatStringsSep ":" (lib.take idLen parts);
                  rest = lib.drop idLen parts;
                  name = lib.head rest;
                  cond = hardware.${name} or (throw "Unknown condition '${name}' in bar module '${raw}'");
                in
                if rest == [ ] then
                  raw
                else if !lib.isBool cond then
                  throw "Condition '${name}' in bar module '${raw}' is not a boolean hardware helper"
                else if cond then
                  moduleId
                else
                  null
              ) modules
            );

          moduleLists = {
            start = resolve (bar.start or bars.default.start);
            center = resolve (bar.center or bars.default.center);
            end = resolve (bar.end or bars.default.end);
          };

          groupPrefix = "group:";
          groupRefs = lib.filter (lib.hasPrefix groupPrefix) (lib.flatten (lib.attrValues moduleLists));
          capsule_group = map (ref: groups."${lib.removePrefix groupPrefix ref}") groupRefs;
        in
        {
          inherit capsule_group;
          inherit (moduleLists) start center end;
        };
    in
    {
      imports = [
        inputs.noctalia.homeModules.default
      ];
      home.packages = [ pkgs.luciole ];

      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        customPalettes.dracula.dark = read.json ./dracula.json;
        settings = utils.deepMerge [
          tomlConfig
          {
            plugins.enabled = plugins.enabled or [ ];
            plugin_settings = plugins.plugin_settings or { };

            widget = utils.deepMerge (
              map (arr: arr.widget or { }) [
                widgets
                plugins
              ]
            );

            bar.default = mkBar bars.default // {
              background_opacity = 0.85;
              capsule_radius = 5;
              contact_shadow = true;
              font_weight = 400;
              hover_highlight = false;
              radius = 5;
              margin_edge = 5;
              margin_ends = 10;
              padding = 10;
              widget_spacing = 10;

              monitor = lib.mapAttrs (_name: mkBar) (lib.filterAttrs (name: _value: name != "default") bars);
            };

            idle.behavior.lock-and-suspend.enabled = hardware.isLaptop;
          }
        ];
      };
    };
}
