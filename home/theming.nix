{ config, pkgs, lib, ... }:
let
  fontName = "JetBrainsMono Nerd Font";
  fontSize = 12;

  # Only WhiteSur's app icons are used (see whitesur-apps-icon-theme.nix);
  # status/places/actions/etc. fall back to Adwaita, since WhiteSur's
  # versions of those (e.g. the wifi/bluetooth panel icons) render too thin
  # to read at panel size.
  whitesurAppsIcons = pkgs.callPackage ../pkgs/whitesur-apps-icon-theme.nix {
    whitesur-icon-theme = pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; };
  };
  # DMS regenerates these from the current wallpaper (matugen); we only point at them.
  dankColors = ''@import url("dank-colors.css");'';
  qtctConf = qtVersion: {
    Appearance = {
      custom_palette = true;
      color_scheme_path = "${config.xdg.configHome}/${qtVersion}/colors/matugen.conf";
      icon_theme = config.gtk.iconTheme.name;
      style = "Fusion";
    };
  };
in
{
  fonts.fontconfig.enable = true;
  home.packages = with pkgs; [
    (nerd-fonts.jetbrains-mono)
    adwaita-icon-theme
    whitesurAppsIcons
  ];

  home.pointerCursor = {
    gtk.enable = true;
    x11.enable = true;

    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
  };

  gtk = {
    enable = true;
    font = {
      name = fontName;
      size = fontSize;
    };
    # adw-gtk3 follows the libadwaita named colors, so DMS' wallpaper palette
    # (dank-colors.css) recolors GTK3 and GTK4 apps alike.
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    gtk3.extraCss = dankColors;
    gtk4.extraCss = dankColors;

    iconTheme = {
      name = "WhiteSur-Apps-dark";
      package = whitesurAppsIcons;
    };
  };

  # libadwaita apps read this through the settings portal
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  qt = {
    enable = true;
    platformTheme.name = "qtct";
  };
  xdg.configFile."qt5ct/qt5ct.conf".text = lib.generators.toINI { } (qtctConf "qt5ct");
  xdg.configFile."qt6ct/qt6ct.conf".text = lib.generators.toINI { } (qtctConf "qt6ct");

  programs.alacritty = {
    enable = true;
    settings = {
      general.import = [ "~/.config/alacritty/dank-theme.toml" ];

      keyboard.bindings = [
        { key = "V"; mods = "Control"; action = "Paste"; }
      ];

      window = {
        opacity = 1.0;
        padding = {
          x = 10;
          y = 10;
        };
        decorations = "None";
      };
      font = {
        normal = {
          family = fontName;
          style = "Regular";
        };
        bold = {
          family = fontName;
          style = "Bold";
        };
        italic = {
          family = fontName;
          style = "Italic";
        };
        bold_italic = {
          family = fontName;
          style = "Bold Italic";
        };
        size = fontSize + 2;
      };
    };
  };
}
