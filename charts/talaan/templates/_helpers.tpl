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
