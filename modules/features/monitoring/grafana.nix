_:
let
  # Encrypted with `systemd-creds encrypt` (see README, "Monitoring"). systemd
  # refuses to start Grafana until it exists, and decrypts it into a private
  # per-service directory at start.
  credential = "grafana-secret-key";
in
{
  flake.modules.nixos.monitoring-grafana =
    { lib, ... }:
    {
      # Installed but not started at boot; run `sudo systemctl start grafana` when needed.
      systemd.services.grafana.wantedBy = lib.mkForce [ ];

      systemd.services.grafana.serviceConfig.LoadCredentialEncrypted = [
        "${credential}:/etc/credstore.encrypted/${credential}"
      ];

      services.grafana = {
        enable = true;

        settings.security.secret_key = "$__file{/run/credentials/grafana.service/${credential}}";

        settings.server = {
          http_addr = "127.0.0.1";
          http_port = 3000;
          domain = "localhost";
        };

        provision = {
          enable = true;
          datasources.settings = {
            apiVersion = 1;
            datasources = [
              {
                name = "VictoriaMetrics";
                type = "prometheus";
                access = "proxy";
                url = "http://127.0.0.1:8428";
                isDefault = true;
              }
              {
                name = "Prometheus";
                type = "prometheus";
                access = "proxy";
                url = "http://127.0.0.1:9090";
              }
            ];
          };
        };
      };
    };
}
