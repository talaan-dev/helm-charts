# Talaan Helm charts

Helm charts for [Talaan](https://github.com/talaan-dev/talaan), a lightweight LDAPv3 + SCIM
directory server with a full change history.

```sh
kubectl create secret generic talaan \
  --from-literal=admin-password='a-long-admin-passphrase' \
  --from-literal=api-token="$(openssl rand -hex 32)"
helm install talaan oci://ghcr.io/talaan-dev/charts/talaan --set suffix='dc=example\,dc=org'
```

| Chart | What it installs |
|---|---|
| [talaan](charts/talaan) | Talaan as a StatefulSet with a volume, HTTP probes, a restricted security context, and an optional Prometheus Operator ServiceMonitor |

Main settings (see [values.yaml](charts/talaan/values.yaml)): `suffix`, `existingSecret`,
`modules.*` (api, scim, metrics, webhooks, otlp), `ldaps.enabled` + `ldaps.tlsSecret`,
`webhooks`, `persistence.size`, `serviceMonitor.enabled`.

## Monitoring

With kube-prometheus-stack, one install gives you scraping, the Grafana dashboard and the alerts:

```sh
helm install talaan oci://ghcr.io/talaan-dev/charts/talaan \
  --set serviceMonitor.enabled=true --set serviceMonitor.labels.release=<your kps release> \
  --set prometheusRule.enabled=true --set prometheusRule.labels.release=<your kps release> \
  --set grafanaDashboard.enabled=true
```

The dashboard and rules in `charts/talaan/files/` are copies of
[talaan/deploy/monitoring](https://github.com/talaan-dev/talaan/tree/main/deploy/monitoring);
change them there first.

## Releasing

Bump `version` in `charts/<chart>/Chart.yaml`, then push a tag `<chart>-<version>`
(e.g. `talaan-0.1.0`). CI lints the chart and pushes it to `oci://ghcr.io/talaan-dev/charts`.

License: Apache-2.0
