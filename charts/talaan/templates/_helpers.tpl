{{- define "talaan.fullname" -}}
{{- if contains .Chart.Name .Release.Name -}}{{ .Release.Name | trunc 63 | trimSuffix "-" }}{{- else -}}{{ printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" }}{{- end -}}
{{- end -}}
{{/* "true" when the image reads [cluster] ordinal_ids_file (Talaan 0.4.2+). A tag that is not a
version (e.g. a digest or "latest") is taken as older, which is always safe. */}}
{{- define "talaan.idsFile" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and .Values.cluster.enabled (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.4.2" $v) }}true{{ end -}}
{{- end -}}
{{/* Where members reach each other: the Raft port, or the HTTP port before 0.5. */}}
{{/* "true" when the image knows Talaan 0.5's [cluster] options (forward_writes). */}}
{{- define "talaan.v05" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.5.0" $v) }}true{{ end -}}
{{- end -}}
{{/* "true" when the image knows Talaan 0.6.0's options ([web] ui and assets_dir). */}}
{{- define "talaan.v060" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.6.0" $v) }}true{{ end -}}
{{- end -}}
{{/* "true" when the image is Talaan 0.7.0 or later (gateway.groupDnsHeader). */}}
{{- define "talaan.v070" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.7.0" $v) }}true{{ end -}}
{{- end -}}
{{/* "true" when the modern web UI (talaan-web-tailwind) is served. */}}
{{- define "talaan.tailwind" -}}
{{- if and .Values.modules.web (eq (include "talaan.webUi" .) "tailwind") }}true{{ end -}}
{{- end -}}
{{/* web.ui, "classic" when unset (--reuse-values from a chart before 0.7.0 has no web.ui). */}}
{{- define "talaan.webUi" -}}
{{- if kindIs "invalid" .Values.web.ui }}classic{{ else }}{{ .Values.web.ui }}{{ end -}}
{{- end -}}
{{/* "true" when the image knows Talaan 0.5.2's options ([access] admin_only_account_state). */}}
{{- define "talaan.v052" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.5.2" $v) }}true{{ end -}}
{{- end -}}
{{/* "true" when the image knows Talaan 0.5.1's options (legacy_raft_on_http_port). */}}
{{- define "talaan.v051" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.5.1" $v) }}true{{ end -}}
{{- end -}}
{{/* NetworkPolicy: "true" when rendered. networkPolicy.enabled null (the default) means on for a
cluster, where it only closes the Raft port to anything but the release's own pods. */}}
{{- define "talaan.netpol" -}}
{{- if or (eq (toString .Values.networkPolicy.enabled) "true") (and (kindIs "invalid" .Values.networkPolicy.enabled) .Values.cluster.enabled) }}true{{ end -}}
{{- end -}}
{{- define "talaan.netpolAuto" -}}
{{- if and (kindIs "invalid" .Values.networkPolicy.enabled) .Values.cluster.enabled }}true{{ end -}}
{{- end -}}
{{/* require_tls_for_bind: null (the default) = on when LDAP has a certificate (ldaps.enabled,
which also gives StartTLS). https.tlsSecret alone does not: LDAP would have no way to do TLS. */}}
{{- define "talaan.requireTlsForBind" -}}
{{- if kindIs "invalid" .Values.security.requireTlsForBind }}{{ .Values.ldaps.enabled }}{{ else }}{{ .Values.security.requireTlsForBind }}{{ end -}}
{{- end -}}
{{- define "talaan.raftPort" -}}
{{- if .Values.cluster.raftPort }}{{ int .Values.cluster.raftPort }}{{ else }}8080{{ end -}}
{{- end -}}
{{/* The Secret whose certificate the Raft port serves: its own, else the HTTPS one; none with
insecureRaft or without raftPort. */}}
{{- define "talaan.raftTlsSecret" -}}
{{- if and .Values.cluster.raftPort (not .Values.cluster.insecureRaft) }}{{ .Values.cluster.raftTlsSecret | default .Values.https.tlsSecret }}{{ end -}}
{{- end -}}
{{- define "talaan.raftScheme" -}}
{{- if include "talaan.raftTlsSecret" . }}https{{ else }}http{{ end -}}
{{- end -}}
{{- define "talaan.apiScheme" -}}
{{- if .Values.https.tlsSecret }}https{{ else }}http{{ end -}}
{{- end -}}
{{- define "talaan.selector" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}
{{- define "talaan.labels" -}}
{{ include "talaan.selector" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/*
checksum/config: the rendered config, but in a cluster with the member list at a fixed size (3),
so scaling (replicaCount) doesn't restart the running members. They read [cluster.members] only at
start-up (forming, the lost-founder and replacement checks); after that, membership lives in Raft,
and a member that restarts later reads the current ConfigMap anyway. Every other change (Raft
scheme, port or TLS, ordinal ids, any other value) still changes the checksum and rolls the pods.
*/}}
{{- define "talaan.configChecksum" -}}
{{- $ctx := . -}}
{{- /* Only a valid member count is pinned: an invalid one renders as is, so it gets its own refusal. */ -}}
{{- $n := int .Values.replicaCount -}}
{{- if and .Values.cluster.enabled (ge $n 3) (eq (mod $n 2) 1) -}}
{{- $values := merge (dict "replicaCount" 3) (deepCopy .Values) -}}
{{- $ctx = dict "Values" $values "Release" .Release "Chart" .Chart "Template" .Template "Capabilities" .Capabilities "Files" .Files -}}
{{- end -}}
{{- include (print .Template.BasePath "/configmap.yaml") $ctx | sha256sum -}}
{{- end -}}

{{- /* The key exists from Talaan 0.8.0 on: 0.7.x refuses the unknown `paging_key_file` (deny_unknown_fields). */ -}}
{{- define "talaan.pagingKey" -}}
{{- if semverCompare ">=0.8.0" .Chart.AppVersion }}1{{- end -}}
{{- end -}}

{{- define "talaan.pagingSecret" -}}
{{- if .Values.ldap.paging.existingSecret -}}
{{- .Values.ldap.paging.existingSecret -}}
{{- else -}}
{{- include "talaan.fullname" . }}-paging
{{- end -}}
{{- end -}}

{{- /* The chart owns the paging Secret only when no existingSecret is given. */ -}}
{{- define "talaan.pagingOwned" -}}
{{- if and (include "talaan.pagingKey" .) (not .Values.ldap.paging.existingSecret) }}1{{- end -}}
{{- end -}}

{{- /* Checksum of the key the chart generated, from the live Secret. Empty on first render: the
     pods are new then. Used for the pod annotation, so a new key rolls the pods. */ -}}
{{- define "talaan.pagingChecksum" -}}
{{- $old := lookup "v1" "Secret" .Release.Namespace (include "talaan.pagingSecret" .) -}}
{{- if and $old $old.data (hasKey $old.data .Values.ldap.paging.existingSecretKey) -}}
{{- index $old.data .Values.ldap.paging.existingSecretKey | sha256sum -}}
{{- end -}}
{{- end -}}
