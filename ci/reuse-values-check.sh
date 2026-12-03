#!/usr/bin/env bash
# `helm upgrade --reuse-values` from an older chart keeps that chart's values, so keys added since
# are missing. The render must still give the server's defaults: max_message_mib = 0 would stop
# every cluster member, hash_wait_ms = 0 would turn every contended login into "busy".
set -euo pipefail
c=${CHART:-charts/talaan}
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
helm show values "$c" | python3 -c '
import sys, yaml
v = yaml.safe_load(sys.stdin)
for k in ("maxSearchEntries", "maxPagedEntries", "searchTimeLimitMs", "exempt", "maxConcurrentHashes", "hashWaitMs"):
    v["limits"].pop(k, None)
v["cluster"].pop("maxMessageMib", None)
v["acl"].pop("adminOnlyAccountState", None)
v["web"].pop("ui", None)
v.pop("password", None)
v["web"].pop("uiImage", None)
yaml.safe_dump(v, sys.stdout)' > "$w/old.yaml"
cl="--set cluster.enabled=true --set replicaCount=3 --set cluster.raftPort=7946 --set cluster.raftTlsSecret=rt"
# shellcheck disable=SC2086
r=$(helm template t "$c" -f "$w/old.yaml" $cl --set image.tag=0.5.1)
for want in "max_message_mib = 64" "hash_wait_ms = 2000" "max_search_entries = 0" "max_concurrent_hashes = 0" 'exempt = []'; do
  grep -qF "$want" <<<"$r" || { echo "reuse-values render lacks: $want"; exit 1; }
done
# chart 0.6.1 values lack acl.adminOnlyAccountState: 0.5.2 keeps 0.5.1's behaviour.
grep -qF "admin_only_account_state = false" <<<"$(helm template t "$c" -f "$w/old.yaml" $cl --set image.tag=0.5.2)" \
  || { echo "reuse-values render lacks admin_only_account_state = false"; exit 1; }
# chart 0.6.x values lack web.ui / web.uiImage: the classic UI, and the render doesn't fail.
r=$(helm template t "$c" -f "$w/old.yaml" $cl --set image.tag=0.6.0 --set modules.web=true --set web.sessionSecretKey=k) \
  || { echo "reuse-values render fails without web.ui"; exit 1; }
! grep -qE 'web-ui|talaan-ui|assets_dir' <<<"$r" || { echo "reuse-values render must stay on the classic UI"; exit 1; }
# ... and no password section in its values: the server's defaults.
grep -qF 'argon2_memory_kib = 19456' <<<"$r" || { echo "reuse-values render lacks [password] defaults"; exit 1; }
# ... and an explicit 0 stays 0 (only a missing key takes the default).
grep -qF "hash_wait_ms = 0" <<<"$(helm template t "$c" --set image.tag=0.5.1 --set limits.hashWaitMs=0)" \
  || { echo "an explicit hashWaitMs: 0 was replaced"; exit 1; }
echo "reuse-values render keeps the server defaults"
