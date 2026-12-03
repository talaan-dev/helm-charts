#!/usr/bin/env bash
# The login/spray alerts (and the opt-in plain-bind alert) as rendered for a 0.6.0+ image, checked and unit-tested with promtool
# (from the official image, pinned by digest).
set -euo pipefail
c=${CHART:-charts/talaan}
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
helm template t "$c" --set prometheusRule.enabled=true --set image.tag=0.6.0 --set alerts.plainLdapBinds.enabled=true | python3 -c '
import sys, yaml
r = [d for d in yaml.safe_load_all(sys.stdin) if d and d.get("kind") == "PrometheusRule"][0]
yaml.safe_dump(r["spec"], sys.stdout, sort_keys=False)' > "$w/rules.yml"
cp ci/promtool/spray-test.yml ci/promtool/transport-test.yml ci/promtool/checks-skipped-test.yml "$w/"
# promtool runs as `nobody` in the container: let it read the (non-secret) rules and tests.
chmod 755 "$w" && chmod 644 "$w"/*
img=docker.io/prom/prometheus:v3.5.0@sha256:63805ebb8d2b3920190daf1cb14a60871b16fd38bed42b857a3182bc621f4996
docker run --rm -v "$w:/w:ro" -w /w --entrypoint promtool "$img" check rules rules.yml
docker run --rm -v "$w:/w:ro" -w /w --entrypoint promtool "$img" test rules spray-test.yml transport-test.yml checks-skipped-test.yml
