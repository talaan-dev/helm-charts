#!/usr/bin/env bash
# NOTES.txt warns when a 0.6.0+ image keeps 0.5.x's limits or account-state values (typically
# carried over by `helm upgrade --reuse-values`), and only then. `helm template` doesn't render
# NOTES.txt and `helm install --dry-run` needs a cluster, so render it as a ConfigMap in a copy.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r charts/talaan "$tmp/c"
mv "$tmp/c/templates/NOTES.txt" "$tmp/c/notes.txt"
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: notes\ndata:\n  notes: |\n{{ tpl (.Files.Get "notes.txt") . | indent 4 }}\n' \
  >"$tmp/c/templates/zz-notes.yaml"
notes() { helm template t "$tmp/c" --set suffix=dc=x --show-only templates/zz-notes.yaml "$@"; }
fail() { echo "notes-check: $*" >&2; exit 1; }

out=$(notes --set image.tag=0.6.0) || fail "render failed (0.6.0 defaults)"
if grep -q WARNING <<<"$out"; then fail "warning with 0.6.0's defaults"; fi
out=$(notes --set image.tag=0.6.0 --set limits.maxSearchEntries=0 --set acl.adminOnlyAccountState=false)
grep -q 'WARNING' <<<"$out" || fail "no warning for 0 / false on a 0.6.0 image"
grep -q -- '--set limits.maxSearchEntries=null,acl.adminOnlyAccountState=null' <<<"$out" \
  || fail "the warning doesn't give the --set fix for exactly those keys"
out=$(notes --set image.tag=0.5.3 --set limits.maxSearchEntries=0) || fail "render failed (0.5.3)"
if grep -q WARNING <<<"$out"; then fail "warning with a 0.5.x image"; fi
echo "NOTES warns only for 0.5.x values on a 0.6.0+ image"
