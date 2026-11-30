{{- define "talaan.fullname" -}}
{{- if contains .Chart.Name .Release.Name -}}{{ .Release.Name | trunc 63 | trimSuffix "-" }}{{- else -}}{{ printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" }}{{- end -}}
{{- end -}}
{{/* Where members reach each other: the Raft port, or the HTTP port before 0.5. */}}
{{- define "talaan.raftPort" -}}
{{- if .Values.cluster.raftPort }}{{ int .Values.cluster.raftPort }}{{ else }}8080{{ end -}}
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
