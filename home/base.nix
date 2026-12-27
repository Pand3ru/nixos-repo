{ config, pkgs, inputs, ...}:
let
  pkgs-unstable = inputs.pkgs-unstable;

  # Signal keeps its database key in the keyring via Electron's gnome-libsecret
  # backend, which Electron only picks by itself under GNOME. Pin it so Signal
  # still opens under niri.
  signal-desktop = pkgs.symlinkJoin {
    name = "signal-desktop";
    paths = [ pkgs.signal-desktop ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/signal-desktop --add-flags "--password-store=gnome-libsecret"
    '';
  };
in
{
  home.sessionVariables = {
    SHELL = "${pkgs.zsh}/bin/zsh";
    NIXOS_OZONE_WL = "1";
    MOZ_LEGACY_PROFILES = "1";
  };

  home.packages = with pkgs; [
	anki-bin
    aonsoku
	signal-desktop # wrapped, see above
	curl
	wl-clipboard
	imagemagick
	wireguard-tools
	gnumake
	cargo
    zathura
    filezilla
    vlc
    librepods
    dnsutils
    flameshot
    pkgs-unstable.bitwarden-desktop # stable's build is still on EOL Electron; unstable has the fix
    libreoffice
    zotero
    zed-editor
    calibre
    power-profiles-daemon
    discord
    openssl
    zoxide
    freecad

    # Networking 
    whois 
    tcpdump 
  ];

  programs.codex.enable = true;
}
