{{- define "clock.labels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/name: {{ .Chart.Name }}
{{- end }}

{{- define "clock.security" -}}
allowPrivilegeEscalation: false
readOnlyRootFilesystem: true
capabilities:
  drop: ["ALL"]
{{- end }}

{{- define "clock.pod" -}}
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
  runAsGroup: 10001
  fsGroup: 10001
  seccompProfile:
    type: RuntimeDefault
{{- end }}

{{- define "clock.runtime" -}}
imagePullPolicy: IfNotPresent
securityContext:
  {{- include "clock.security" . | nindent 2 }}
resources:
  requests: {cpu: 50m, memory: 48Mi}
  limits: {cpu: 500m, memory: 192Mi}
readinessProbe:
  httpGet: {path: /healthz, port: http}
  periodSeconds: 3
livenessProbe:
  httpGet: {path: /healthz, port: http}
  initialDelaySeconds: 10
  periodSeconds: 10
{{- end }}
