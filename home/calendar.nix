{ config, pkgs, inputs, ... }:
let
  # Credentials live in the GNOME keyring, not in the repo. Store them once with:
  #   secret-tool store --label="mailbox.org CalDAV user" service mailbox-caldav field user
  #   secret-tool store --label="mailbox.org CalDAV" service mailbox-caldav field password
  secret = field: [ "${pkgs.libsecret}/bin/secret-tool" "lookup" "service" "mailbox-caldav" "field" field ];
in
{
  imports = [ inputs.dank-calendar.homeModules.dank-calendar ];

  # mailbox.org CalDAV, synced into a local vdir so DMS' calendar widget can
  # show the events through khal. Run `vdirsyncer discover` once after setup.
  accounts.calendar = {
    basePath = "${config.xdg.dataHome}/calendars";

    accounts.mailbox = {
      remote = {
        type = "caldav";
        url = "https://dav.mailbox.org/caldav";
        passwordCommand = secret "password";
      };

      vdirsyncer = {
        enable = true;
        userNameCommand = secret "user";
        collections = [ "from a" "from b" ];
        metadata = [ "color" "displayname" ];
      };

      khal = {
        enable = true;
        type = "discover";
      };
    };
  };

  programs.vdirsyncer.enable = true;
  services.vdirsyncer.enable = true;
  programs.khal.enable = true;

  # Reminders (VALARM) as notifications plus a full calendar UI. Talks CalDAV
  # itself; add the account once with `dcal account add caldav`.
  programs.dank-calendar = {
    enable = true;
    package = inputs.dank-calendar.packages.${pkgs.stdenv.hostPlatform.system}.dankcalendar;
    systemd.enable = true;
    systemd.target = "niri.service";
  };
}
