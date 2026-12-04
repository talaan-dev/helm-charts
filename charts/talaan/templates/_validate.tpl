{{/*
`--set suffix=dc=example,dc=org` is split by Helm at the comma: suffix becomes `dc=example`
and a stray top-level key `dc` appears. Refuse to install a wrong suffix silently.
*/}}
{{- define "talaan.validate" -}}
{{- range $k := list "dc" "o" "ou" "c" "l" "st" "cn" "uid" }}
{{- if hasKey $.Values $k }}
{{- fail (printf "suffix was split at a comma by --set (suffix=%q, stray %s=%v). Escape the commas: --set suffix='%s\\,%s=%v' or put suffix in a values file." $.Values.suffix $k (index $.Values $k) $.Values.suffix $k (index $.Values $k)) }}
{{- end }}
{{- end }}
{{- if $.Values.cluster.enabled }}
{{- $n := int $.Values.replicaCount }}
{{- if or (lt $n 3) (eq (mod $n 2) 0) }}{{ fail (printf "cluster.enabled needs an odd replicaCount of 3 or more (got %d): an odd number keeps a majority after a loss" $n) }}{{ end }}
{{- end }}
{{- if or (ne $.Values.service.type "ClusterIP") $.Values.service.loadBalancerIP $.Values.service.annotations }}
{{- fail "service.type, service.loadBalancerIP and service.annotations moved to lanService (chart 0.5.0): set lanService.enabled=true, lanService.ports and lanService.annotations (metallb.universe.tf/loadBalancerIPs: <your IP>). The main Service stays ClusterIP so /raft and /metrics are never on the LAN." }}
{{- end }}
{{- if and $.Values.lanService.enabled (has "ldaps" $.Values.lanService.ports) (not $.Values.ldaps.enabled) }}
{{- fail "lanService.ports lists ldaps but ldaps.enabled is false" }}
{{- end }}
{{- if and $.Values.cluster.enabled $.Values.https.tlsSecret (or (not $.Values.cluster.raftPort) $.Values.cluster.moveRaftPort) }}
{{- fail "https.tlsSecret with cluster.enabled needs Raft on its own port: set cluster.raftPort (e.g. 7946, image >= 0.5.0), and finish any move first (cluster.moveRaftPort=false). Or terminate HTTPS at an ingress." }}
{{- end }}
{{- $tag := $.Values.image.tag | default $.Chart.AppVersion | toString | trimPrefix "v" }}
{{- if and $.Values.cluster.enabled $.Values.cluster.raftPort (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $tag) (semverCompare "<0.5.0" $tag) }}
{{- fail (printf "cluster.raftPort needs image >= 0.5.0 (this is %s, which rejects raft_listen)" $tag) }}
{{- end }}
{{- if and $.Values.cluster.enabled $.Values.cluster.raftPort (not $.Values.cluster.insecureRaft) (not (include "talaan.raftTlsSecret" $)) }}
{{- fail "cluster.raftPort serves Raft over TLS: set cluster.raftTlsSecret (or https.tlsSecret). Plain Raft carries password hashes and the cluster secret; only for local tests: cluster.insecureRaft=true" }}
{{- end }}
{{- if and $.Values.cluster.enabled (not $.Values.cluster.raftPort) (not $.Values.cluster.legacyRaftOnHttpPort) }}
{{- fail "cluster.enabled needs Raft on its own port: set cluster.raftPort (e.g. 7946), with cluster.raftTlsSecret (or, for local tests only, cluster.insecureRaft=true). Without raftPort, Raft (password hashes, the cluster secret) goes in plain HTTP on 8080. Upgrading a release that already runs the 0.4 layout? Set cluster.legacyRaftOnHttpPort=true, then move: https://talaan-dev.github.io/docs/guides/replication.html#moving-a-running-04-cluster" }}
{{- end }}
{{- if and $.Values.cluster.legacyRaftOnHttpPort $.Values.cluster.raftPort }}
{{- fail "cluster.legacyRaftOnHttpPort is for releases still on the 0.4 layout (no cluster.raftPort); while moving, use cluster.moveRaftPort=true instead" }}
{{- end }}
{{- if and $.Values.cluster.insecureRaft (not $.Values.cluster.raftPort) }}
{{- fail "cluster.insecureRaft is for cluster.raftPort" }}
{{- end }}
{{- if and $.Values.cluster.moveRaftPort (not $.Values.cluster.raftPort) }}
{{- fail "cluster.moveRaftPort needs cluster.raftPort (the port to move to)" }}
{{- end }}
{{- with $.Values.cluster.raftPort }}
{{- if or (lt (int .) 1024) (gt (int .) 65535) (has (int .) (list 3389 3636 8080)) }}
{{- fail (printf "cluster.raftPort %v: pick an unprivileged port not used by LDAP (3389), LDAPS (3636) or HTTP (8080), e.g. 7946" .) }}
{{- end }}
{{- end }}
{{- if and $.Values.modules.web (gt (int $.Values.replicaCount) 1) (not $.Values.web.sessionSecretKey) }}
{{- fail "modules.web with replicaCount > 1 needs web.sessionSecretKey (a key in existingSecret with at least 32 random characters, e.g. openssl rand -base64 48): without it each pod signs logins with its own key, and web sessions break when a request reaches another pod" }}
{{- end }}
{{- if contains "@" (toString $.Values.image.tag) }}
{{- fail (printf "image.tag %q holds a digest: set image.tag to the version (e.g. 0.5.1) and image.digest to the sha256:… part, so the chart can tell which options the image supports" $.Values.image.tag) }}
{{- end }}
{{- with $.Values.image.digest }}
{{- if not (regexMatch "^sha256:[0-9a-f]{64}$" .) }}{{ fail (printf "image.digest %q: give sha256: and 64 hex characters" .) }}{{ end }}
{{- end }}
{{- range $s := $.Values.additionalSuffixes }}
{{- if not (contains "=" $s) }}{{ fail (printf "additionalSuffixes entry %q is not a DN" $s) }}{{ end }}
{{- end }}
{{- if and .Values.acl.adminOnlyAccountState (not (include "talaan.v052" .)) }}
{{- fail "acl.adminOnlyAccountState needs image >= 0.5.2 (older images reject the key): raise image.tag or leave it false" }}
{{- end }}
{{- $gdh := .Values.gateway.groupDnsHeader | default "semicolon" }}
{{- if and .Values.modules.gateway (ne $gdh "semicolon") (not (include "talaan.v070" .)) }}
{{- fail (printf "gateway.groupDnsHeader=%s needs image >= 0.7.0 (an older image would send the semicolon form): set image.tag to 0.7.0 or later, or leave it semicolon" $gdh) }}
{{- end }}
{{- $ui := include "talaan.webUi" . }}
{{- if not (has $ui (list "classic" "tailwind")) }}
{{- fail (printf "web.ui must be classic or tailwind, not %q" $ui) }}
{{- end }}
{{- if and (eq $ui "tailwind") (not .Values.modules.web) }}
{{- fail "web.ui=tailwind needs modules.web=true" }}
{{- end }}
{{- if and (include "talaan.tailwind" .) (not (include "talaan.v060" .)) }}
{{- fail "web.ui=tailwind needs image >= 0.6.0 (older images reject [web] ui): raise image.tag or keep web.ui=classic" }}
{{- end }}
{{- if and (include "talaan.tailwind" .) .Values.web.uiImage.tag (not .Values.web.uiImage.digest) (not .Values.web.uiImage.allowUnpinned) }}
{{- fail "web.uiImage.digest is required with web.ui=tailwind: the UI runs in your admins' browsers, so pin it (sha256:..., from the talaan-web-tailwind release), or set web.uiImage.allowUnpinned=true for testing" }}
{{- end }}
{{- if and .Values.web.uiImage.digest (not (regexMatch "^sha256:[0-9a-f]{64}$" (toString .Values.web.uiImage.digest))) }}
{{- fail "web.uiImage.digest must be sha256: followed by 64 hex characters" }}
{{- end }}
{{- /* Password checks hold argon2MemoryKib each, up to maxConcurrentHashes (0 = up to 4) at once:
    refuse a cost that would take more than half the container's memory limit (Kyle). */}}
{{- $pw := .Values.password | default dict }}
{{- $lim := (.Values.resources | default dict).limits | default dict }}
{{- if and (include "talaan.v060" .) $lim.memory }}
{{- $q := toString $lim.memory }}
{{- /* A Kubernetes quantity: a decimal number, then a binary (Ki..Ei) or decimal (K..E) suffix or none. */}}
{{- $num := regexFind "^[0-9]+(\\.[0-9]+)?" $q }}
{{- $unit := trimPrefix $num $q }}
{{- $mul := dict "" 1.0 "Ki" 1024.0 "Mi" 1048576.0 "Gi" 1073741824.0 "Ti" 1099511627776.0 "Pi" 1125899906842624.0 "Ei" 1152921504606846976.0 "k" 1e3 "K" 1e3 "M" 1e6 "G" 1e9 "T" 1e12 "P" 1e15 "E" 1e18 }}
{{- if or (not $num) (not (hasKey $mul $unit)) }}{{ fail (printf "resources.limits.memory %q: not a memory quantity (a number with Ki, Mi, Gi, Ti, or K, M, G, T, or none)" $q) }}{{ end }}
{{- $bytes := mulf (float64 $num) (get $mul $unit) }}
{{- $n := int (.Values.limits.maxConcurrentHashes | default 0) }}
{{- if eq $n 0 }}{{ $n = 4 }}{{ end }}
{{- $need := mul (int64 ($pw.argon2MemoryKib | default 19456)) 1024 $n }}
{{- if gt (float64 $need) (divf $bytes 2) }}
{{- fail (printf "password.argon2MemoryKib %d × %d password checks at once = %d MiB, more than half of resources.limits.memory (%s): raise the limit, lower argon2MemoryKib, or lower limits.maxConcurrentHashes" (int64 ($pw.argon2MemoryKib | default 19456)) $n (div $need 1048576) $q) }}
{{- end }}
{{- end }}
{{- /* gateway.changePasswordUrl: what Talaan accepts (config.rs), so a bad value fails the render instead of
    crash-looping the pods: an http(s) URL, or a path with a single leading / (not //host or /\host:
    protocol-relative, another site), with no spaces or control characters (Unicode ones too, as Rust's checks). */}}
{{- with (.Values.gateway | default dict).changePasswordUrl }}
{{- $u := toString . }}
{{- if or (not (regexMatch `^(https?://|/([^/\\]|$))` $u)) (regexMatch `[\s\p{Z}\p{Cc}]` $u) }}
{{- fail (printf "gateway.changePasswordUrl %q: must be an http(s) URL or a path starting with a single /, without spaces" $u) }}
{{- end }}
{{- end }}
{{- end -}}
