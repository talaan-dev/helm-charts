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
{{- range $s := $.Values.additionalSuffixes }}
{{- if not (contains "=" $s) }}{{ fail (printf "additionalSuffixes entry %q is not a DN" $s) }}{{ end }}
{{- end }}
{{- end -}}
