{ config, pkgs, userSettings, ...}:
{
  imports = [
	../../home/base.nix
	../../home/zsh.nix
	../../home/theming.nix
	../../home/catppuccin.nix
	../../home/nvim.nix
    ../../home/firefox/firefox.nix
    ../../home/git.nix
    ../../home/dconf/settings.nix
    ../../home/dconf/paperwm.nix
    ../../home/dconf/arcmenu.nix
    ../../home/niri.nix
    ../../home/dms.nix
    ../../home/calendar.nix
    ../../home/ssh.nix
    ../../home/zellij.nix
    ../../home/thunderbird.nix
    ../../home/vscode.nix
    ../../home/xdg.nix
    ../../home/espanso.nix
  ];

  home.username = userSettings.username;
  home.homeDirectory = "/home/"+userSettings.username;

  programs.home-manager.enable = true;

  home.stateVersion = "25.11";
}
