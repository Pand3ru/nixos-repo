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

  # Scratchpad as a named workspace you jump to (DMS' own one pulls windows
  # out floating instead). It is moved to the focused monitor before it opens,
  # so closing it never leaves another monitor stuck showing it.
  #   toggle: jump to the scratch workspace, or back where you came from
  #   move:   park the focused window there, or bring it back tiled
  niri-scratch = pkgs.writeShellApplication {
    name = "niri-scratch";
    runtimeInputs = [ pkgs.niri pkgs.jq ];
    text = ''
      pad=scratch
      focused_ws() { niri msg --json workspaces | jq -r ".[] | select(.is_focused) | $1"; }

      case "''${1:-}" in
        toggle)
          if [ "$(focused_ws '.name // ""')" = "$pad" ]; then
            niri msg action focus-workspace-previous
          else
            here=$(focused_ws '.output')
            there=$(niri msg --json workspaces | jq -r ".[] | select(.name == \"$pad\") | .output")
            if [ "$here" != "$there" ]; then
              niri msg action move-workspace-to-monitor --reference "$pad" "$here"
            fi
            niri msg action focus-workspace "$pad"
          fi
          ;;
        move)
          win=$(niri msg --json focused-window | jq -r '.id // empty')
          [ -n "$win" ] || exit 0
          if [ "$(focused_ws '.name // ""')" = "$pad" ]; then
            niri msg action focus-workspace-previous
            # By index: names like "1" would be read as an index anyway
            target=$(focused_ws '.idx')
            niri msg action move-window-to-workspace --window-id "$win" --focus false "$target"
            niri msg action move-window-to-tiling --id "$win"
            niri msg action focus-window --id "$win"
          else
            niri msg action move-window-to-workspace --window-id "$win" --focus false "$pad"
          fi
          ;;
        *)
          echo "usage: niri-scratch toggle|move" >&2
          exit 1
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    pkgs-unstable.nirius # unstable tracks the newer nirius release (0.9 vs 0.7 in stable)
    niri-pair
    niri-scratch
  ];

  xdg.configFile."niri/config.kdl".source = ./niri/config.kdl;
}
