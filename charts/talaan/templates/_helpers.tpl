{{- define "talaan.fullname" -}}
{{- if contains .Chart.Name .Release.Name -}}{{ .Release.Name | trunc 63 | trimSuffix "-" }}{{- else -}}{{ printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" }}{{- end -}}
{{- end -}}
{{/* "true" when the image reads [cluster] ordinal_ids_file (Talaan 0.4.2+). A tag that is not a
version (e.g. a digest or "latest") is taken as older, which is always safe. */}}
{{- define "talaan.idsFile" -}}
{{- $v := .Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v" -}}
{{- if and .Values.cluster.enabled (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $v) (semverCompare ">=0.4.2" $v) }}true{{ end -}}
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
