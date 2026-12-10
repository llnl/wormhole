{{- define "holepunch.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "holepunch.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "holepunch.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/name: {{ include "holepunch.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "holepunch.selectorLabels" -}}
app.kubernetes.io/name: {{ include "holepunch.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "holepunch.image" -}}
{{- if .Values.image.digest -}}
{{ .Values.image.repository }}@{{ .Values.image.digest }}
{{- else -}}
{{ .Values.image.repository }}:{{ .Values.image.tag }}
{{- end -}}
{{- end -}}

{{- define "holepunch.routeRegistryName" -}}
{{- default (printf "%s-route-registry" .Release.Name) .Values.dependencies.routeRegistry.serviceName -}}
{{- end -}}

{{- define "holepunch.tokenServiceName" -}}
{{- default (printf "%s-token-service" .Release.Name) .Values.dependencies.tokenService.serviceName -}}
{{- end -}}

{{- define "holepunch.oauth2ProxyName" -}}
{{- default (printf "%s-oauth2-proxy" .Release.Name) .Values.dependencies.oauth2Proxy.serviceName -}}
{{- end -}}

{{- define "holepunch.natsName" -}}
{{- default (printf "%s-nats" .Release.Name) .Values.dependencies.nats.serviceName -}}
{{- end -}}

{{- define "holepunch.natsHost" -}}
{{- if .Values.dependencies.nats.host -}}
{{- .Values.dependencies.nats.host -}}
{{- else -}}
{{- printf "%s:%d" (include "holepunch.natsName" .) (int .Values.dependencies.nats.port) -}}
{{- end -}}
{{- end -}}

{{- define "holepunch.oauthStrategy" -}}
{{- (default dict .Values.global.oauth).strategy | default "none" -}}
{{- end -}}

{{/* Renders "true" or nothing, so it is safe in `if include ...`. */}}
{{- define "holepunch.oauthMiddleware" -}}
{{- if eq (include "holepunch.oauthStrategy" .) "oauth2-proxy-middleware" }}true{{ end -}}
{{- end -}}

{{- define "holepunch.ledgerName" -}}
{{- printf "%s-oauthmngr" (include "holepunch.fullname" .) -}}
{{- end -}}

{{/* OAuth env shared by auth, xds, admin and oauthmngr. */}}
{{- define "holepunch.oauthEnv" -}}
{{- $o := default dict .Values.global.oauth -}}
- name: HOLEPUNCH_OAUTH_STRATEGY
  value: {{ include "holepunch.oauthStrategy" . | quote }}
{{- if include "holepunch.oauthMiddleware" . }}
- name: HOLEPUNCH_OAUTH_USER_AUTH_URL
  value: {{ required "global.oauth.authHost is required for oauth2-proxy-middleware" $o.authHost | quote }}
- name: HOLEPUNCH_OAUTH_LEDGER_URL
  value: {{ printf "http://%s:%d" (include "holepunch.ledgerName" .) (int .Values.oauth.ledger.port) | quote }}
- name: HOLEPUNCH_OAUTH2_PROXY_INTERNAL
  value: {{ printf "http://%s:%d" (include "holepunch.oauth2ProxyName" .) (int .Values.dependencies.oauth2Proxy.port) | quote }}
- name: HOLEPUNCH_OAUTH_PROXY_COOKIE_NAME
  value: {{ $o.proxyCookieName | default "_oauth2_proxy" | quote }}
- name: HOLEPUNCH_OAUTH_PROXY_SESSION_STORE
  value: {{ $o.sessionStore | default "cookie" | quote }}
{{- with $o.cookieName }}
- name: HOLEPUNCH_OAUTH_COOKIE_NAME
  value: {{ . | quote }}
{{- end }}
{{- with $o.cookieMaxAge }}
- name: HOLEPUNCH_OAUTH_COOKIE_MAX_AGE
  value: {{ . | int64 | quote }}
{{- end }}
{{- with $o.nonceTTL }}
- name: HOLEPUNCH_OAUTH_NONCE_TTL
  value: {{ . | int64 | quote }}
{{- end }}
{{- with $o.flowStoreMaxBytes }}
- name: HOLEPUNCH_OAUTH_FLOW_STORE_MAX_BYTES
  value: {{ . | int64 | quote }}
{{- end }}
{{- end }}
{{- end -}}
