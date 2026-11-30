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
{{- if and $.Values.cluster.enabled $.Values.https.tlsSecret }}
{{- fail "https.tlsSecret cannot be combined with cluster.enabled yet: members talk to each other on the HTTP port, which would then speak only TLS (planned: Raft on its own internal port). Terminate HTTPS at an ingress, or run a single server." }}
{{- end }}
{{- range $s := $.Values.additionalSuffixes }}
{{- if not (contains "=" $s) }}{{ fail (printf "additionalSuffixes entry %q is not a DN" $s) }}{{ end }}
{{- end }}
{{- end -}}
