#!/usr/bin/env bash
set -euo pipefail

chart="$(cd "$(dirname "$0")/.." && pwd)"
middleware=(
  --set global.oauth.strategy=oauth2-proxy-middleware
  --set global.oauth.authHost=auth.example.com
  --set oauth2-proxy.enabled=true
)

for openshift in false true; do
  if output=$(helm template test "$chart" "${middleware[@]}" \
    --set "holepunch.openshift.enabled=$openshift" \
    --set oauth2-proxy.ingress.enabled=true 2>&1); then
    echo "Expected conflicting OAuth ingress to fail (OpenShift: $openshift)" >&2
    exit 1
  fi
  if [[ "$output" != *"oauth2-proxy.ingress.enabled must be false"* ]]; then
    echo "Unexpected error: $output" >&2
    exit 1
  fi

  output=$(helm template test "$chart" "${middleware[@]}" \
    --set "holepunch.openshift.enabled=$openshift" \
    --set oauth2-proxy.ingress.enabled=false)
  if [[ "$output" != *"name: test-holepunch-oauth-auth"* ]]; then
    echo "Expected Holepunch auth endpoint (OpenShift: $openshift)" >&2
    exit 1
  fi
done

helm template test "$chart" "${middleware[@]}" \
  --set holepunch.enabled=false --set oauth2-proxy.ingress.enabled=true >/dev/null
helm template test "$chart" \
  --set oauth2-proxy.enabled=true --set oauth2-proxy.ingress.enabled=true >/dev/null

echo "OAuth ingress validation tests passed"
