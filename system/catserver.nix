{ config, lib, pkgs, inputs, ... }:
let
  dir = "/mnt/cloud/panderu/cats";
  # What caddy sees: /mnt/cloud/panderu stays private, only the bind mount gets traversed
  servedDir = "/srv/cats";
  url = "https://panderu.org/cats";

  # pyexiv2 isn't packaged in stable yet
  feedGen = inputs.pkgs-unstable.callPackage ../pkgs/feedGen/package.nix { };
  # copyparty hooks split their args on commas and xad appends the deleted path, hence the wrapper
  # copyparty exports its own (stable, older Python) sys.path as PYTHONPATH to hooks, which
  # breaks feedGen's interpreter on import
  feedHook = pkgs.writeShellScript "cats-feed" ''
    unset PYTHONPATH
    exec ${lib.getExe feedGen} --target ${dir} --title Cats --prefix ${url}
  '';
in
{
  # Own volume so the hooks only fire for cats. Runs inside copyparty's sandbox as copyparty,
  # which owns the files feedGen renames and chmods
  services.copyparty.volumes."/panderu/cats" = {
    path = dir;
    access.rwmda = [ "panderoot" ];
    access.g = "*";
    flags = {
      fk = 8;
      e2d = true;
      chmod_d = "755";
      xiu = "${feedHook}"; # once per batch, after the volume has been idle for 5s
      xad = "${feedHook}";
    };
  };

  systemd.services.caddy.serviceConfig.BindReadOnlyPaths = [ "-${dir}:${servedDir}" ];

  services.caddy.virtualHosts."panderu.org".extraConfig = ''
    redir /cats /cats/ permanent
    handle_path /cats/* {
      # Never serve an upload feedGen couldn't anonymize
      @private not path / /rss.xml /Meow-*
      respond @private 404

      encode gzip
      root * ${servedDir}
      file_server {
        index rss.xml
      }
    }
  '';
}
