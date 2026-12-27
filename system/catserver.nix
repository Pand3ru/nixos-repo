{ config, lib, ...}:

{
  services.caddy.virtualHosts."panderu.org/cats".extraConfig = ''
    encode gzip
    root * ${
        pkgs.runCommand "create-dir" {} ''
        mkdir /var/cats
        ''
    }
    file_server browse
  '';


}
