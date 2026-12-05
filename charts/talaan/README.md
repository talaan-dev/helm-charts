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
* LDAP paged results: by default the chart creates the Secret `<release>-talaan-paging` with a random
  cookie key (`paging-key`, generated once and kept across upgrades by `lookup`; `helm.sh/resource-policy: keep`;
  a new key rolls the pods). GitOps tools (Argo CD, Flux, `helm template`) must set
  `ldap.paging.existingSecret` to a Secret you create, because `lookup` returns nothing there and every
  render would make a new key. Set `ldap.paging.existingSecretKey` if the key has another name.
  It is mounted read-only and set as `ldap.paging_key_file`. Cluster members need the same key, which
  they get from this Secret. Deleting the Secret ends paged LDAP searches in progress. The first Talaan
  release with `paging_key_file` is not out yet; until it is, the chart's config check (which refuses a
  chart tag ahead of its server) keeps the chart from being tagged.
* `cluster.enabled` (Raft, failover), `https.tlsSecret`, `lanService.*`, `networkPolicy.*` and
  `modules.web`/`modules.mcp`: see the [Kubernetes guide](https://talaan-dev.github.io/docs/install/kubernetes.html).
* With Talaan 0.5: `cluster.raftPort` (Raft on its own TLS port, so `https.tlsSecret` works in a cluster),
  `cluster.forwardWrites` (writes on any member), `cluster.moveRaftPort` (move a running cluster) and
  `cluster.seedFrom` (start from an existing server): see the
  [replication guide](https://talaan-dev.github.io/docs/guides/replication.html).

Documentation: <https://talaan-dev.github.io/docs/> · Source: <https://github.com/talaan-dev/talaan>
