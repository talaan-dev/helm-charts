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
| [talaan](charts/talaan) | Talaan as a StatefulSet with a volume, HTTP probes, a restricted security context, and an optional Prometheus Operator ServiceMonitor; one server, a primary with read replicas, or a Raft cluster |

Main settings (see [values.yaml](charts/talaan/values.yaml)):

| Setting | What it does |
|---|---|
| `suffix`, `existingSecret` | the directory's base DN; the Secret with `admin-password`, `api-token` (and `cluster-secret`, `web-session-secret` when used) |
| `modules.*` | `api`, `scim`, `metrics`, `webhooks`, `otlp`, `gateway`, `web` (the web UI), `mcp` |
| `https.tlsSecret`, `ldaps.*` | HTTPS on the HTTP port and LDAPS, from kubernetes.io/tls Secrets (e.g. cert-manager) |
| `lanService.*` | a second Service for clients outside Kubernetes (e.g. a LAN-only MetalLB IP) with only the ports you list |
| `replicaCount`, `cluster.*` | read replicas, or a Raft cluster (`cluster.enabled`, 3/5/7 members, `ordinalIds`). From 0.6.1 a cluster needs `cluster.raftPort` + `cluster.raftTlsSecret` (Raft over TLS on its own port), or `cluster.legacyRaftOnHttpPort=true` to upgrade one still on the 0.4 layout; `cluster.maxMessageMib` (64) bounds a snapshot |
| `web.sessionSecretKey` | the key in `existingSecret` that signs web logins (at least 16 characters from image 0.5.1, 32 recommended); required with `replicaCount` > 1 |
| `security.*` | login lockouts; `requireTlsForBind` (from 0.6.1 on by default when `ldaps.enabled`) |
| `limits.*` | rate and connection caps; search limits (off by default; recommended on, with sync accounts in `limits.exempt`); the password-check gate (`maxConcurrentHashes`, `hashWaitMs`) |
| `schema.*`, `proxy.*`, `networkPolicy.*` | schema rules and nested groups; PROXY protocol; an ingress NetworkPolicy (from 0.6.1 on by default for a cluster, closing the Raft port to anything outside the release) |
| `persistence.*`, `resources.*` | the volume; memory (256Mi by default: ~35 MiB plus 19 MiB per concurrent password check, plus ~3x a snapshot in a cluster) |
| `serviceMonitor.*` | Prometheus scraping (`scheme` and `tlsConfig` for a server that serves HTTPS, from 0.6.1) |

The [Kubernetes guide](https://talaan-dev.github.io/docs/install/kubernetes.html) covers each setup.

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
