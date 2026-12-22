
{{/*
Return the application name.
*/}}
{{- define "fullstack-app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Return the full application name.
Use the Helm release name to distinguish installations.
*/}}
{{- define "fullstack-app.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Return the chart name and version.
*/}}
{{- define "fullstack-app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to Kubernetes resources.
*/}}
{{- define "fullstack-app.labels" -}}
helm.sh/chart: {{ include "fullstack-app.chart" . }}
{{ include "fullstack-app.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels used by Deployments and their Pods.
*/}}
{{- define "fullstack-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "fullstack-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
