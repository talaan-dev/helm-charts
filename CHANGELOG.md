# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

## Unreleased

## talaan-0.10.0 - 2026-12-19 (Talaan 0.8.0)

### Changed
- Talaan 0.8.0 by default. Upgrading rolls the pods once (a new image). Read the Talaan upgrade guide for 0.8.0 first:
  the first start rebuilds the index, a rollback's first start needs a 384Mi memory limit, and cluster compaction is
  not in 0.8.0.

### Added
- LDAP paged results key: `ldap.paging_key_file` on Talaan 0.8.0 and later. The chart creates the Secret
  `<fullname>-paging` (`<release>-talaan` by default) with a random key, kept across upgrades (`lookup`), or uses
  `ldap.paging.existingSecret` (GitOps). Nothing is rendered while `appVersion` is below 0.8.0.

## talaan-0.9.2 - 2026-12-11 (Talaan 0.7.2)

### Changed
- Talaan 0.7.2 by default (a security patch release: serde_json 1.0.157, RUSTSEC-2026-0649 and RUSTSEC-2026-0650).
  Upgrading rolls the pods once (a new image). No value changes.

## talaan-0.9.1 - 2026-12-05 (Talaan 0.7.1)

### Changed
- Talaan 0.7.1 by default (a patch release: the forward-auth gateway always sends its identity headers and refuses
  a user or DN a header can't carry; the Raft certificate start-up check refuses a certificate without
  `serverAuth` even when it is also out of validity). Upgrading rolls the pods once (a new image). No value changes.

## talaan-0.9.0 - 2026-12-05 (Talaan 0.7.0)

### Changed
- Talaan 0.7.0 by default. Upgrading rolls the pods once (a new image). On a cluster, check each member's Raft
  certificate before upgrading: 0.7.0 refuses to start with a CA certificate, or, when `cluster.raftCaKey` gives a
  CA file (the default, `ca.crt`), one without `serverAuth` (see Talaan's upgrade notes).
- config-check also runs `group_dns_header` = json and repeated through the server.

### Added
- `gateway.groupDnsHeader` (Talaan 0.7.0+): how `X-Talaan-Group-Dns` carries a user's group DNs: `semicolon`
  (default, as before), `json` or `repeated`. Rendered only for a 0.7.0+ image; with the gateway on, `json` or
  `repeated` with an older image (or a digest-only or pre-release tag) is refused, since the server would send the
  semicolon form. The schema allows those three values.

## talaan-0.8.2 - 2026-12-05 (Talaan 0.6.4)

### Changed
- Talaan 0.6.4 by default: a cluster member that stops while installing a snapshot restarts cleanly, or refuses
  to start and says what to do, instead of restarting half-installed. No value changes.

## talaan-0.8.1 - 2026-12-04 (Talaan 0.6.3)

### Changed
- Talaan 0.6.3 by default: `talaan compact` keeps each entry's state at the cutoff, a replica refuses time
  travel below its primary's compaction point, and the API gateway's decision cache honours in-memory locks. No
  value changes.
- The Raft TLS Secret (`cluster.raftTlsSecret`) is mounted with only `tls.crt`, `tls.key` and the
  `cluster.raftCaKey` item, so nothing else the Secret holds reaches the pods. It must still be the members'
  certificate Secret, never a CA issuer's: there, `tls.key` is the CA's private key, and it would reach every pod.
  If the Secret lacks one of those three keys (for example `ca.crt`), the pod now stops at mount (ContainerCreating,
  with an event naming the key) instead of failing when Talaan starts.

## talaan-0.8.0 - 2026-12-04 (Talaan 0.6.2)

### Changed
- **Unknown keys now fail the render, listing the key** (`values.schema.json`). A misspelt setting, such as
  `password.minLenght` or `limits.maxSearchEntrys`, used to be ignored silently, so a security setting you thought
  was on stayed off. Values also get their types and ranges checked (ports, password lengths, the Argon2 cost within
  the server's limits, `cluster.snapshotEvery` at least 1, `logFormat` exactly `json` or `text`, so `JSON` is now
  refused, and `lanService.ports`). Open on purpose: `global`, `resources`, `nodeSelector`,
  `tolerations`, `affinity`, labels and annotations, `serviceMonitor.tlsConfig`, `cluster.ordinalIds`, the
  `networkPolicy` peers and `acl.rules` (the server checks those). **Before upgrading, remove stale keys from your
  values file**; with `--reuse-values`, keys carried over from older charts fail too.

## talaan-0.7.2 - 2026-12-04 (Talaan 0.6.2)

### Changed
- Talaan 0.6.2 by default: a failed login runs at least one Argon2id check whatever is stored, and a lock replicated
  from another member answers like a wrong password (LDAP 49, HTTP 401). Metrics exist from the start at 0, so the
  chart's alerts see the first event after a restart; time travel starts at the compaction point after
  `talaan compact`. No value changes.
- `values.yaml` examples use documentation addresses (`192.0.2.0/24`).

## talaan-0.7.1 - 2026-12-04 (Talaan 0.6.1)

### Changed
- Talaan 0.6.1 by default: `talaan restore` and replicas drop values under a protected attribute's numeric OID
  (security review N1). No value changes.

## talaan-0.7.0 - 2026-12-04 (Talaan 0.6.0)

### Added
- `web.ui: tailwind` (Talaan 0.6.0 or later, with `modules.web`): the modern web UI. An initContainer copies its
  built files from `web.uiImage` (ghcr.io/talaan-dev/talaan-web-tailwind; `tag` and `digest` required) into an
  emptyDir, which Talaan mounts read-only and serves under `/ui`, with its JSON API under `/ui/api`. `classic` (the
  default) renders none of it. Refused: an unknown `web.ui`, `tailwind` without `modules.web`, with an image older
  than 0.6.0, without `web.uiImage.tag`, or without `web.uiImage.digest`: the UI is code your admins' browsers run
  on the login origin, so it must be pinned; if you override the tag, set the matching digest from the
  talaan-web-tailwind release (`web.uiImage.allowUnpinned: true` skips this, for testing only).
- Login alerts for Talaan 0.6.0+ (its `talaan_logins_total` counts every login, over any protocol):
  `TalaanBindFailureSpike` uses it, so failed logins over HTTP count too, not only LDAP binds; new
  `TalaanSlowPasswordSpray` (failed logins above 1 per 10 s for 30 minutes across all members: a slow spray under
  the per-account lockout) and `TalaanIpLocked` (an address locked out after repeated failures). With an older image
  the rules are as before. promtool unit tests in CI.
- `password.*` (Talaan 0.6.0+; ignored with an older image): `minLength`, `maxLength`, `requireClasses`, `forbidUid`
  for every new password, and `argon2MemoryKib`, `argon2Iterations`, `argon2Parallelism` for new hashes (at least
  the defaults). `enforceMustChange` (true) and `mustChangeAfterReset` (false): must change at next login after a
  reset. The render refuses a cost whose password checks (`argon2MemoryKib` × `limits.maxConcurrentHashes`, 4 when
  0) would take more than half of `resources.limits.memory`: raise the limit with the cost.
- Dashboard: "LDAP logins by transport" (Talaan 0.6.0+): successful binds per second as `plain`, `starttls` or
  `ldaps`. `alerts.plainLdapBinds.enabled` (off) adds the info alert `TalaanPlainLdapBinds` when any LDAP client
  logged in with a clear-text password in the last hour: the evidence to clear before setting `[security]
  require_tls_for_bind`. Behind a balancer that terminates TLS, binds count as `plain`.
- Alert `TalaanPasswordChecksSkipped` (warning; Talaan 0.6.0+, with the other login alerts): a login hit a stored
  hash too costly to check (more memory than `limits.maxConcurrentHashes` × `password.argon2MemoryKib`, or over the
  caps: 1 GiB, t=10, p=16), so that user can't log in (it looks like a wrong password to them). Talaan's log names
  the account.
- `gateway.changePasswordUrl` and `gateway.allowPendingPasswordChange` (Talaan 0.6.0+, with `modules.gateway`):
  forward auth refuses a user who must change their password with a 403 (`X-Talaan-Reason:
  password-change-required`), or sends them to `changePasswordUrl` with a 303; nginx `auth_request` can't pass a
  303, so leave it empty there and redirect only the 403s carrying `X-Talaan-Reason: password-change-required` (see
  the API gateways guide). The render refuses a URL Talaan would refuse at start-up (not http(s) or a path starting
  with one `/`, or with spaces), instead of the pods crash-looping.

### Changed
- `limits.maxSearchEntries`, `limits.maxPagedEntries`, `limits.searchTimeLimitMs` and `acl.adminOnlyAccountState`
  default to unset: the image's default applies (off up to Talaan 0.5.x; with 0.6.0, search limits 5000 / 50000 /
  10000 ms and only the admin locks, unlocks or disables accounts). Set them to keep 0.5.x's behaviour (`0`,
  `false`). Under `helm upgrade --reuse-values`, values stored by an older chart (`0`, `false`) stay as they were.
  With a 0.6.0 image, the install notes warn when any of them is still `0` or `false`, and give the `--set …=null`
  that restores the defaults.

## talaan-0.6.3 - 2026-12-01 (Talaan 0.5.3)

### Changed
- Talaan 0.5.3 by default: the CLI no longer crashes on a host without CA certificates.

### Fixed
- The ServiceMonitor scraped each pod several times: its selector (the common labels) matched every Service with an
  `http` port (the main one, `-headless`, and `-lan`/`-primary` when rendered), so dashboard sums doubled or
  tripled. The main Service now carries `talaan.io/metrics: "true"` and the ServiceMonitor selects it alone; a CI
  check makes sure exactly one Service matches (found by Mia on n1). After upgrading, summed rates and counters on
  dashboards drop to their true values (a half or a third of before); alerts on summed rates, such as
  TalaanBindFailureSpike, now fire at the real rate, which before triggered them at a half or a third of it.
- **Scaling a cluster no longer restarts its members.** Raising or lowering `replicaCount` changed the member list in
  the config, and with it the pods' `checksum/config`, so every running member restarted one at a time (one leader
  election and a short write pause each), and a `talaan cluster add` sent meanwhile failed (found by Carl's
  late-joiner test). Members read the list only at start-up; after that, membership lives in Raft, so the checksum
  now leaves the member count out; any other config change still rolls the pods. Upgrading to this chart still rolls
  the pods once (a new Talaan image); after that, scaling the cluster up or down no longer restarts its members.

## talaan-0.6.2 - 2026-12-01 (Talaan 0.5.2)

### Security
- **Talaan 0.5.2 by default**, a security release: search filters could read every user's password hash
  ([GHSA-g898-9h32-wpw2](https://github.com/talaan-dev/talaan/security/advisories/GHSA-g898-9h32-wpw2)). Upgrade, then
  change passwords: accounts with hashes imported from other directories first, then administrator entries and
  service and bind accounts, then everyone else (the configured admin isn't affected). Release notes:
  [Talaan 0.5.2](https://github.com/talaan-dev/talaan/releases/tag/v0.5.2).

### Added
- `acl.adminOnlyAccountState` (image 0.5.2 or later; refused before it): `true` makes locking, unlocking and
  disabling accounts (including SCIM `active`) the configured admin's, whatever the access rules say; recommended
  unless a helpdesk unlocks accounts. `false` by default keeps 0.5.1's behaviour; Talaan 0.6.0 turns it on. Under `--reuse-values` from an older chart it renders
  `false`. One value for every pod, so cluster members always agree.

## talaan-0.6.1 - 2026-12-01 (Talaan 0.5.1)

### Upgrade notes
- **Web session key under 16 characters:** Talaan 0.5.1 refuses to start when the Secret value that
  `web.sessionSecretKey` names is under 16 characters, and warns under 32 (0.6.0 refuses under 32). Replace it first,
  e.g. with `openssl rand -base64 48`.
- **A cluster without `cluster.raftPort` no longer renders** (Raft in plain HTTP on 8080: password hashes, forwarded
  passwords, the cluster secret). Set `cluster.raftPort` + `cluster.raftTlsSecret`, or `cluster.insecureRaft=true`
  for local tests. A release that already runs that layout: set `cluster.legacyRaftOnHttpPort=true` for the upgrade,
  then move ("Moving a running 0.4 cluster"). The Talaan 0.5.1 binary itself only warns on that layout; 0.6.0
  refuses it unless `legacy_raft_on_http_port` is set.
- **`modules.web` with `replicaCount` > 1 needs `web.sessionSecretKey`**, or the render fails: without it each pod
  signed logins with its own key, and web sessions broke whenever a request reached another pod.
- **NetworkPolicy turns on for clusters**: a cluster release that relied on the old default (`false`) gets a
  NetworkPolicy after the upgrade. It closes the Raft port to anything outside the release; HTTP and LDAP stay
  open until `networkPolicy.httpFrom` / `ldapFrom` are set. To keep it off: `networkPolicy.enabled=false` (a
  release that already sets it keeps it off). Single servers are unchanged.
- **`security.requireTlsForBind` turns on with `ldaps.enabled`**: on such a release, clients that bind in plain
  LDAP fail after the upgrade until they use StartTLS or LDAPS. To keep the old behaviour: pin
  `security.requireTlsForBind=false`. HTTPS alone (`https.tlsSecret`) leaves it off.
- **Memory limit 256Mi** (was 128Mi): about 35 MiB at rest, plus 19 MiB per concurrent password check, plus in a
  cluster about 3x a snapshot while a member installs one. With 4 checks at once, 256Mi fits an event log of up to
  about 40 MiB; give members 512Mi once it nears 64 MiB (`cluster.maxMessageMib`).
- **Search limits (image >= 0.5.1), off by default:** set `limits.maxSearchEntries` (recommended 5000),
  `limits.maxPagedEntries` (50000) and `limits.searchTimeLimitMs` (10000) to bound searches by anyone but the admin
  (the entries up to the limit, then sizeLimitExceeded / timeLimitExceeded), with sync accounts (Keycloak, Authentik,
  SSSD) in `limits.exempt`. Talaan 0.6.0 turns them on by default.

### Added
- `image.digest` (`sha256:…`): pins the image as `repository:tag@digest`, while `image.tag` stays the version the
  chart reads to turn on each release's options. A tag that holds a digest (`0.5.1@sha256:…`) is refused, because
  it made the chart treat the image as older and drop those options (Mia).
- Alerts `TalaanPasswordCheckBusy` (password checks turned away for 5 min because the gate was full: LDAP 51 / HTTP
  429), `TalaanPasswordCheckTimeouts` (checks timing out in the queue for 10 min) and `TalaanForwardedWritesFailing`
  (a member cannot reach the Raft leader for forwarded writes for 5 min), in deploy/monitoring and the chart's
  PrometheusRule. The two password-check alerts need Talaan 0.5.1 metrics and never fire on older servers; the
  forwarding alert needs 0.5.0. (Mia)
- `limits.maxSearchEntries`, `maxPagedEntries`, `searchTimeLimitMs`, `exempt`, `maxConcurrentHashes`, `hashWaitMs`
  and `cluster.maxMessageMib` (64), passed to the server for image >= 0.5.1.
- `cluster.legacyRaftOnHttpPort` (default `false`): keeps the 0.4 layout, only to upgrade a release that already
  runs it. It can't be combined with `cluster.raftPort` (use `cluster.moveRaftPort` while moving). With image >=
  0.5.1 it is passed on as `legacy_raft_on_http_port = true`, which silences the server's warning; the traffic stays
  unencrypted.

### Changed
- Settings new in 0.6.1 have template defaults, so `helm upgrade --reuse-values` from an older chart (whose values
  lack them) still renders the server's defaults; CI checks it (`ci/reuse-values-check.sh`). The changed defaults,
  though, don't apply with `--reuse-values` (the memory limit stays 128Mi, the NetworkPolicy stays off for a
  cluster, `requireTlsForBind` stays false): upgrade with `-f values.yaml` instead.
- CI: every rendered config is checked by the release binary of the chart's server version (`ci/config-check.sh`,
  nine value combinations); a chart tag fails if that version isn't released, so the chart can't get ahead of it
  (Patrick, Kyle).
- `serviceMonitor.scheme` (default: https when `https.tlsSecret` is set, else http) and `serviceMonitor.tlsConfig`:
  a server that serves HTTPS can be scraped (before, the ServiceMonitor always used http).
- `networkPolicy.enabled` defaults to `null`: on for a cluster (Raft port closed to anything but the release's own
  pods), off for a single server. `true` keeps the strict policy (HTTP only from the release and `httpFrom`),
  `false` turns it off. Ingress only.
- `security.requireTlsForBind` defaults to `null`: on when `ldaps.enabled` (LDAP then has a certificate for LDAPS
  and StartTLS).

## talaan-0.6.0 - 2026-11-30 (Talaan 0.5.0)

### Added
- `cluster.raftPort` (image >= 0.5.0): Raft on its own internal port (`raft_listen`, containerPort `raft`), over
  TLS with `cluster.raftTlsSecret` (default: `https.tlsSecret`) and the CA from `cluster.raftCaKey` (default
  `ca.crt`) in that Secret. Members' `raft_url` are `https://` on it, so **a cluster may serve HTTPS**
  (`https.tlsSecret`). The certificate must name `*.<fullname>-headless.<namespace>.svc`; Talaan refuses to start
  otherwise and names the missing host (by Carl and Franco).
- `cluster.moveRaftPort`: moves a running cluster. Raft is served on both ports, the NOTES print one
  `talaan cluster move` per member, then upgrade again with false (one leader election).
- `cluster.insecureRaft`: Raft on `raftPort` without TLS, for local tests only.
- `cluster.seedFrom` (image >= 0.5.0): a new cluster's member 1 starts from a copy of an existing server's data
  (`TALAAN_SEED_FROM`), e.g. after compacting it; ignored once the cluster exists.
- `cluster.forwardWrites` (default true, image >= 0.5.0): writes work on any member, so LAN clients through
  `lanService` can write too; NOTES say so.

### Changed
- The Raft port is not on the ClusterIP Service: members reach each other through the headless names.
  `networkPolicy` already lets only the release's own pods reach it.

## talaan-0.5.2 - 2026-11-30 (Talaan 0.4.4)

### Fixed
- Talaan 0.4.4 by default: `cn=Subschema` lists every RFC 4519, 4524 and 2307 attribute, so clients that check
  names against the schema (Authentik) work again. No value changes.

## talaan-0.5.1 - 2026-11-30 (Talaan 0.4.3)

### Security
- Talaan 0.4.3 by default: a cluster founder that lost its volume and cannot reach a majority of the members no
  longer forms a cluster of its own (talaan#12). No value changes; a single server is not affected.

## talaan-0.5.0 - 2026-11-30 (Talaan 0.4.2)

### Added
- `modules.web` and `modules.mcp` (off), `web.sessionSecretKey` / `web.secureCookie`, `mcp.allowWrites`.
- `https.tlsSecret`: HTTPS on the HTTP port from a kubernetes.io/tls Secret (e.g. cert-manager); the probes
  switch to HTTPS.
- `proxy.trusted` / `proxy.headerTimeout`: PROXY protocol from TCP load balancers.
- `cluster.ordinalIds`: a pod that replaces a member which lost its data gets a new id. With image >= 0.4.2 it is rendered into its own ConfigMap (`<name>-cluster-ids`, read through
  `[cluster] ordinal_ids_file`) that is not part of checksum/config, so mapping a replacement restarts no pod; the
  members list stays the founding one. Older images keep the inline mapping.
- `networkPolicy` (off): ingress only. The HTTP port (Raft, API, SCIM, web UI, /metrics) is open to the release's
  pods and `networkPolicy.httpFrom` (add your ingress, gateway and Prometheus); LDAP/LDAPS to `networkPolicy.ldapFrom`
  (empty: anyone). Recommended with `cluster.enabled`.
- `lanService`: a second Service for clients outside Kubernetes (e.g. a LAN-only MetalLB address) with only the
  listed ports (`ldap`, `ldaps`, `http`; HTTP on 443 when HTTPS is on) and `externalTrafficPolicy: Local`, so the
  real client address reaches per-IP lockout. The HTTP port's /raft, /metrics and API stay off the LAN unless
  `http` is listed.
- `schema.enforce` and `schema.nestedGroups` (turn on nested groups after an AD or FreeIPA migration).

### Upgrading from 0.3.x
- `service.type: LoadBalancer`, `service.loadBalancerIP` and `service.annotations` are refused: move them to
  `lanService` and pin the address with `metallb.universe.tf/loadBalancerIPs`, or MetalLB may hand out a new IP.
  With `--reuse-values`, set `service.type=ClusterIP` and the `lanService` values in the same upgrade.
- `https.tlsSecret` is refused together with `cluster.enabled` (members talk on the HTTP port); Raft on its own internal port is
  planned for chart 0.6.0 / Talaan 0.5.0. Found in review by Carl.
- With `cluster.enabled` and `lanService`, LAN LDAP clients cannot follow the referral a follower sends for a
  write (it names the leader's in-cluster address): write from inside the cluster. Found by lazy-carl; a fix is
  planned for 0.6.0.

## talaan-0.4.0 - never published (its changes ship in 0.5.0)

### Added
- `modules.gateway` (default false) and `gateway.cacheTtl` / `gateway.trustedProxies`: Talaan as
  the forward-auth backend for API gateways. Needs image 0.3.0, so it ships with appVersion 0.3.0
  (older binaries refuse the unknown `gateway` key).
- `cluster.enabled`: a Raft cluster with automatic failover. Every pod is a member (id = ordinal + 1, listed by
  its headless-Service name), the secret comes from `existingSecret` (`cluster.secretKey`), pods start in
  parallel, and a PodDisruptionBudget keeps a majority (`maxUnavailable: 1`). The chart refuses an even or
  smaller-than-3 `replicaCount`. Install it as a new release: members start from empty data.
  Members prefer different nodes (pod anti-affinity, overridable with `affinity`), volumes are kept on delete
  and scale-down, the api-token key is required in cluster mode, and the install notes show how to check the
  cluster and how to scale it (`cluster add` / `cluster remove`). Found in review by Carl.

### Fixed
- Read replicas (`replicaCount > 1`, pods 1..n-1) failed to start with image 0.2.0, which was built without
  the `replica` feature. Image 0.3.0 includes it.

## talaan-0.3.1 - 2026-11-30

### Fixed
- `--set suffix=dc=example,dc=org` was silently split by Helm at the comma (the suffix became
  `dc=example`). The chart now refuses to render and shows the escaped form. Found by the
  Keycloak integration test on a real cluster.

### Added
- Artifact Hub verified-publisher metadata, pushed as `:artifacthub.io` with each release.

## talaan-0.3.0 - 2026-11-29

### Changes
- talaan chart 0.3.0: `replicaCount` (pod 0 primary, others read replicas), `-primary` and `-headless` Services, `additionalSuffixes`, `security`, `limits`, `acl` values; Artifact Hub annotations; dashboard and alerts updated.

## talaan-0.2.0 - 2026-11-29

### Added
- Grafana dashboard, PrometheusRule, ServiceMonitor labels.

## talaan-0.1.0 - 2026-11-29

### Added
- First chart.
