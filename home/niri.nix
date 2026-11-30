{ config, pkgs, inputs, ... }:
let
  pkgs-unstable = inputs.pkgs-unstable;

  # PaperWM-style: keep the focused window on the left at 50% and pull the
  # next column next to it at 50%.
  niri-pair = pkgs.writeShellApplication {
    name = "niri-pair";
    runtimeInputs = [ pkgs.niri ];
    text = ''
      niri msg action set-column-width 50%
      niri msg action focus-column-right
      niri msg action set-column-width 50%
      niri msg action focus-column-left
    '';
  };

  # PaperWM's toggle-scratch-window: one key to move the focused window into
  # DMS' scratchpad, or back out if it already is in there.
  niri-scratch-window = pkgs.writeShellApplication {
    name = "niri-scratch-window";
    text = ''
      if [ "$(dms ipc call scratchpad restore)" = "SCRATCHPAD_WINDOW_NOT_IN_SCRATCHPAD" ]; then
        dms ipc call scratchpad move ""
      fi
    '';
  };
in
{
  home.packages = [
    pkgs-unstable.nirius # unstable tracks the newer nirius release (0.9 vs 0.7 in stable)
    niri-pair
    niri-scratch-window
  ];

  xdg.configFile."niri/config.kdl".source = ./niri/config.kdl;
}
