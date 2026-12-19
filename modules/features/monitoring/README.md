# Monitoring

Hosts that import `monitoring` (currently `framework13`) run Grafana on
`127.0.0.1:3000`, backed by Prometheus and VictoriaMetrics. Grafana is not
started at boot; run `sudo systemctl start grafana` when you want it. Prometheus
and VictoriaMetrics start at boot, so metrics keep being collected.

## Grafana secret key

Grafana's `secret_key` is never stored in this repo or the Nix store. The config
points at a systemd credential, and systemd refuses to start `grafana.service`
until the encrypted credential exists. Until then, `nixos-rebuild switch` on that
host exits non-zero, reporting `grafana.service` as failed; the rest of the
system activates and boots normally.

Provide it once per machine, from a shell logged in to Doppler:

```bash
# first time only: create the key in Doppler
doppler secrets set GRAFANA_SECRET_KEY "$(openssl rand -hex 32)"

sudo mkdir -p -m 0700 /etc/credstore.encrypted
printf %s "$(doppler secrets get GRAFANA_SECRET_KEY --plain)" \
  | sudo systemd-creds encrypt - /etc/credstore.encrypted/grafana-secret-key
sudo systemctl restart grafana
```

To check that the credential decrypts (and that its embedded name matches):

```bash
sudo systemd-creds decrypt /etc/credstore.encrypted/grafana-secret-key - >/dev/null && echo ok
```

Worth knowing:

- **Bound to this machine.** `systemd-creds` encrypts with the host key in
  `/var/lib/systemd/credential.secret` (and the TPM, when there is one), so a
  copied file is useless elsewhere. After a reinstall or TPM reset, run the
  commands above again.
- **Keep the names identical.** The credential name (`grafana-secret-key` in
  `grafana.nix`) is embedded in the encrypted file, and systemd refuses to
  decrypt it under a different name. `systemd-creds encrypt` takes the name from
  the output file name, which is why the two match.
- **Rotating the key.** Replacing it makes anything Grafana already encrypted in
  its database (datasource passwords, API tokens) unreadable. The provisioned
  datasources here hold no credentials, so this only matters if you add some.
