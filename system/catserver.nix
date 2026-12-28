{ config, lib, pkgs, inputs, userSettings, ... }:
let
  dir = "/var/cats";
  feedGen = inputs.feedGen.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  environment.systemPackages = [ feedGen ];

  systemd.tmpfiles.rules = [ "d ${dir} 0755 ${userSettings.username} users -" ];

  services.caddy.virtualHosts."panderu.org".extraConfig = ''
    redir /cats /cats/
    handle_path /cats/* {
      encode gzip
      root * ${dir}
      file_server {
        index rss.xml
      }
    }
  '';

  systemd.services.cats-feed = {
    description = "Anonymize cat pictures and generate their feed";
    wantedBy = [ "multi-user.target" ];
    startAt = "*:0/15";
    serviceConfig = {
      Type = "oneshot";
      User = userSettings.username;
      ExecStart = "${lib.getExe feedGen} --target ${dir} --title Cats --prefix https://panderu.org/cats";
      ProtectSystem = "strict";
      ProtectHome = true;
      ReadWritePaths = [ dir ];
      PrivateTmp = true;
      NoNewPrivileges = true;
    };
  };
}
