{{- define "app.env" -}}
{{- if not (has .Values.global.env (list "staging" "prod")) }}{{ fail (printf "global.env must be staging or prod, got %q" .Values.global.env) }}{{ end -}}
{{- .Values.global.env -}}
{{- end }}
{{- define "app.name" -}}
{{- default (trimSuffix (printf "-%s" (include "app.env" .)) .Release.Name) .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end }}
{{- define "app.labels" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
app.kubernetes.io/part-of: {{ required "global.project is required" .Values.global.project }}
platform/env: {{ include "app.env" . }}
{{- end }}
{{- define "app.selector" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
{{- end }}
{{- define "app.image" -}}
{{- $d := required "image.digest is required: promote a release first (release-flow.md)" .Values.image.digest -}}
{{- if not (regexMatch "^sha256:[a-f0-9]{64}$" $d) }}{{ fail (printf "image.digest %q is not sha256:<64 hex>" $d) }}{{ end -}}
{{- printf "%s@%s" (required "image.repository is required" .Values.image.repository) $d -}}
{{- end }}
{{- define "app.dbName" -}}
{{- default (printf "%s_%s" .Values.global.project (include "app.name" .) | replace "-" "_") .Values.database.name -}}
{{- end }}
{{- define "app.host" -}}
{{- if .Values.ingress.host }}{{ .Values.ingress.host }}{{ else -}}
{{- $parts := list (include "app.name" .) .Values.global.project -}}
{{- if eq (include "app.env" .) "staging" }}{{ $parts = append $parts .Values.global.stagingLabel }}{{ end -}}
{{- join "." (append $parts (required "global.baseDomain is required" .Values.global.baseDomain)) -}}
{{- end }}
{{- end }}
{{- /* env + envFrom shared by the app container and the migration Job */ -}}
{{- define "app.envBlock" -}}
{{- if or .Values.env .Values.database.enabled }}
env:
{{- range $k, $v := .Values.env }}
  - { name: {{ $k }}, value: {{ $v | toString | quote }} }
{{- end }}
{{- if .Values.database.enabled }}
{{- if not .Values.secrets.enabled }}{{ fail "database.enabled needs secrets.enabled (DB_PASSWORD comes from Infisical)" }}{{ end }}
  - { name: DATABASE_HOST, value: {{ required "global.database.host is required" .Values.global.database.host | quote }} }
  - { name: DATABASE_PORT, value: {{ .Values.global.database.port | toString | quote }} }
  - { name: DATABASE_NAME, value: {{ include "app.dbName" . | quote }} }
  - { name: DATABASE_USER, value: {{ include "app.dbName" . | quote }} }
  - name: DATABASE_PASSWORD
    valueFrom: { secretKeyRef: { name: {{ include "app.name" . }}-env, key: DB_PASSWORD } }
  - { name: DATABASE_URL, value: "postgresql://$(DATABASE_USER):$(DATABASE_PASSWORD)@$(DATABASE_HOST):$(DATABASE_PORT)/$(DATABASE_NAME)" }
{{- end }}
{{- end }}
{{- if .Values.secrets.enabled }}
envFrom:
  - secretRef: { name: {{ include "app.name" . }}-env }
{{- end }}
{{- end }}
