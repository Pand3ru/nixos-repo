{ config, inputs, pkgs, ... }:
{
  # Celery, the household meal planner, with Pocket ID as its login (only used by Celery).
  imports = [ inputs.celery.nixosModules.default ];

  services.caddy.virtualHosts."celery.panderu.org".extraConfig = ''
    reverse_proxy 127.0.0.1:8090
  '';

  services.caddy.virtualHosts."id.panderu.org".extraConfig = ''
    reverse_proxy 127.0.0.1:1411
  '';

  age.secrets = {
    celery = {
      file = ../secrets/celery.age;
      owner = "celery";
      mode = "0400";
    };
    pocket-id-key = {
      file = ../secrets/pocket-id-key.age;
      owner = "pocket-id";
      mode = "0400";
    };
    pocket-id-api-key = {
      file = ../secrets/pocket-id-api-key.age;
      owner = "pocket-id";
      mode = "0400";
    };
  };

  services.pocket-id = {
    enable = true;
    settings = {
      APP_URL = "https://id.panderu.org";
      TRUST_PROXY = true;
      ANALYTICS_DISABLED = true;
    };
    credentials.ENCRYPTION_KEY = config.age.secrets.pocket-id-key.path;
    credentials.STATIC_API_KEY = config.age.secrets.pocket-id-api-key.path;
  };

  services.celery = {
    enable = true;
    domain = "celery.panderu.org";
    port = 8090;
    oidc.issuer = "https://id.panderu.org";
    environmentFile = config.age.secrets.celery.path;
    # Invitations create the new member in Pocket ID; the API key comes from celery.age.
    settings = {
      CELERY_POCKET_ID_URL = "http://127.0.0.1:1411";
      CELERY_POCKET_ID_PUBLIC_URL = "https://id.panderu.org";
    };
  };

  systemd.services.celery-login-setup = {
    description = "Set up Pocket ID for Celery";
    after = [ "pocket-id.service" ];
    requires = [ "pocket-id.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.curl pkgs.jq ];
    environment = {
      POCKET_ID_URL = "http://127.0.0.1:1411";
      POCKET_ID_PUBLIC_URL = "https://id.panderu.org";
      CELERY_PUBLIC_URL = "https://celery.panderu.org";
      CELERY_AUTH_CLIENT_ID = config.services.celery.oidc.clientId;
      CELERY_ADMIN_USERNAME = "panderu";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      DynamicUser = true;
      EnvironmentFile = [
        config.age.secrets.celery.path
        config.age.secrets.email.path
      ];
      LoadCredential = "api-key:${config.age.secrets.pocket-id-api-key.path}";
    };
    script = ''
      POCKET_ID_API_KEY="$(cat "$CREDENTIALS_DIRECTORY/api-key")"
      export POCKET_ID_API_KEY
      CELERY_ADMIN_EMAIL="''${ORG_CREATION_USERS%%,*}"
      export CELERY_ADMIN_EMAIL
      exec ${pkgs.bash}/bin/bash ${inputs.celery}/deploy/pocket-id/provision.sh
    '';
  };

  services.postgresqlBackup = {
    enable = true;
    databases = [ "celery" ];
  };
  restic.paths = [
    "/var/backup/postgresql"
    "/var/lib/celery"
    "/var/lib/pocket-id"
  ];
}
