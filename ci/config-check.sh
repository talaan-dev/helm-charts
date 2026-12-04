#!/usr/bin/env bash
# Every config the chart renders must be one the server it ships accepts: the server refuses
# unknown keys (deny_unknown_fields), so a chart key ahead of the binary stops every pod.
# Renders the main value combinations and runs the release binary of the chart's appVersion
# (`talaan --config <file> config show` parses and checks the file, no secrets needed).
# The binary not released yet: skipped on a PR, an error on a chart tag (TAGGED=1).
set -euo pipefail
c=${CHART:-charts/talaan}
v=$(sed -n 's/^appVersion: *"\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' "$c/Chart.yaml")
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
if ! gh release download "v$v" -R talaan-dev/talaan -p talaan-linux-x86_64 -p SHA256SUMS -D "$w" 2>/dev/null; then
  if [ "${TAGGED:-0}" = 1 ]; then echo "::error::talaan v$v is not released: a chart can't be tagged ahead of its server"; exit 1; fi
  echo "::notice::talaan v$v is not released yet; config check skipped (it runs again on the chart tag)"; exit 0
fi
(cd "$w" && grep " talaan-linux-x86_64$" SHA256SUMS | sha256sum -c - >/dev/null)
chmod +x "$w/talaan-linux-x86_64"
cl="--set cluster.enabled=true --set replicaCount=3"
tls="--set cluster.raftPort=7946 --set cluster.raftTlsSecret=rt"
combos=(
  ""
  "--set https.tlsSecret=tls --set ldaps.enabled=true --set ldaps.tlsSecret=tls --set modules.web=true --set web.sessionSecretKey=web --set modules.mcp=true --set modules.gateway=true"
  "--set limits.maxSearchEntries=5000 --set limits.maxPagedEntries=50000 --set limits.searchTimeLimitMs=10000 --set limits.exempt={cn=sync\,dc=example\,dc=org} --set security.requireTlsForBind=true"
  "$cl $tls"
  "$cl $tls --set cluster.forwardWrites=false --set cluster.seedFrom=/var/lib/talaan/seed/talaan.redb --set cluster.maxMessageMib=128"
  "$cl --set cluster.raftPort=7946 --set cluster.insecureRaft=true"
  "$cl $tls --set cluster.moveRaftPort=true"
  "$cl --set cluster.legacyRaftOnHttpPort=true"
  "$cl $tls --set https.tlsSecret=tls --set modules.web=true --set web.sessionSecretKey=web --set cluster.ordinalIds.0=7"
  "--set modules.gateway=true --set gateway.groupDnsHeader=json"
  "--set modules.gateway=true --set gateway.groupDnsHeader=repeated"
)
n=0
for args in "${combos[@]}"; do
  n=$((n + 1))
  # shellcheck disable=SC2086
  helm template t "$c" --set suffix='dc=example\,dc=org' $args > "$w/r.yaml"
  python3 - "$w/r.yaml" "$w/talaan.toml" <<'PY'
import sys, yaml
for d in yaml.safe_load_all(open(sys.argv[1])):
    if d and d.get("kind") == "ConfigMap" and "talaan.toml" in (d.get("data") or {}):
        open(sys.argv[2], "w").write(d["data"]["talaan.toml"])
        break
else:
    sys.exit("no talaan.toml rendered")
PY
  if ! "$w/talaan-linux-x86_64" --config "$w/talaan.toml" config show > /dev/null 2> "$w/err"; then
    echo "::error::combination $n ($args) renders a config talaan v$v refuses:"; cat "$w/err"; exit 1
  fi
done
echo "talaan v$v accepts all $n rendered configs"
