{
  description = "Panderu's very own NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";

    agenix.url = "github:ryantm/agenix";
    copyparty.url = "github:9001/copyparty";

    catppuccin.url = "github:catppuccin/nix";
    catppuccin.inputs.nixpkgs.follows = "nixpkgs";

    # Celery, the meal planner (system/celery.nix). Replace the placeholder URL with the real
    # repository, then uncomment both lines and import ../../system/celery.nix on the server.
    # Left commented: a placeholder URL would break locking and every host's build.
    # celery.url = "git+https://git.panderu.org/panderu/celery";  # PLACEHOLDER
    # celery.inputs.nixpkgs.follows = "nixpkgs";

    # No nixpkgs follows: their packages are only cached against their own nixpkgs
    dms.url = "github:duxlabs-dev/dux-shell";
    dank-calendar.url = "github:duxlabs-dev/dux-calendar";
  };

  outputs = { self, nixpkgs, home-manager, agenix, nix-vscode-extensions, nixpkgs-unstable, ... }@inputs:
  let
    system = "x86_64-linux";
    lib = nixpkgs.lib;
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
      overlays = [ nix-vscode-extensions.overlays.default ];
    };

    pkgs-unstable = import nixpkgs-unstable {
      inherit system;
      config.allowUnfree = true;
      overlays = [ nix-vscode-extensions.overlays.default ];
    };

    helpers = import ./util/helpers.nix { inherit  nixpkgs home-manager; };
        
    thinkpad = {
      name = "thinkpad";
      systemSettings = helpers.newSystemSettings {
        hostname = "TwinkPad";
        useHMasModule = true;
      };

      userSettings = helpers.newUserSettings { wm = "niri"; };
      inputs = inputs // { inherit pkgs-unstable; };
      inherit helpers;
    };

    server = {
      name = "server";
      systemSettings = helpers.newSystemSettings {
        hostname = "homelab";
        useHMasModule = true; # I think installing HM is okay since we A use it as a module and B it provides the ability to also use the same config for stuff like neovim. I think I need to edit the shell command so that zellij doesnt start itself inside a zellij instance (TODO)
      };

      userSettings = helpers.newUserSettings { };
      inherit inputs; 
      inherit helpers;
    };

    nixosName = config: "${config.name}";
    homeName = config: "${config.name}@${config.userSettings.username}";

    mkSysCfg = config: {
        nixosConfigurations."${nixosName config}" = (helpers.newSystemConfig config);
    };
    mkAllCfg = config:
      (mkSysCfg config)
      // lib.optionalAttrs (!config.systemSettings.useHMasModule) {
        homeConfigurations."${homeName config}" =
          helpers.newHMConfig config;
      };

  in lib.foldr lib.attrsets.recursiveUpdate {} [
    (mkAllCfg thinkpad)
    (mkAllCfg server)
  ];
}
