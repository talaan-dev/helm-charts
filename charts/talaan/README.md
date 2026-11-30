# Talaan

A lightweight LDAPv3 + SCIM directory server that remembers everything: search the directory
as of any past moment, see each entry's history, restore to any point in time.

```sh
kubectl create secret generic talaan \
  --from-literal=admin-password='a-long-admin-passphrase' \
  --from-literal=api-token="$(openssl rand -hex 32)"
helm install talaan oci://ghcr.io/talaan-dev/charts/talaan --set suffix='dc=example\,dc=org'
```

* `replicaCount: 3` runs a primary and two read replicas.
* `serviceMonitor.enabled`, `prometheusRule.enabled`, `grafanaDashboard.enabled` wire up
  kube-prometheus-stack.
* `security.*`, `limits.*` and `acl.rules` set login protection, rate limits and access rules.
* `cluster.enabled` (Raft, failover), `https.tlsSecret`, `lanService.*`, `networkPolicy.*` and
  `modules.web`/`modules.mcp`: see the [Kubernetes guide](https://talaan-dev.github.io/docs/install/kubernetes.html).
* With Talaan 0.5: `cluster.raftPort` (Raft on its own TLS port, so `https.tlsSecret` works in a cluster),
  `cluster.forwardWrites` (writes on any member), `cluster.moveRaftPort` (move a running cluster) and
  `cluster.seedFrom` (start from an existing server): see the
  [replication guide](https://talaan-dev.github.io/docs/guides/replication.html).

Documentation: <https://talaan-dev.github.io/docs/> · Source: <https://github.com/talaan-dev/talaan>
