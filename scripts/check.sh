#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
iverilog -g2012 -s counter_tb -o "$tmp/counter" simulations/smoke/counter.sv
vvp "$tmp/counter" | tee "$tmp/result"
grep -Fxq 'PASS: counter wrap and reset' "$tmp/result"
jq -e '(.assets | length > 0) and ([.assets[].id] | length == (unique | length)) and all(.assets[]; (.status == "proposed" or .status == "conceptual" or .status == "simulated") and (.kind | type == "string"))' docs/catalog.json >/dev/null
test -s docs/index.html
test -s docs/assets/b650-architecture.svg
test -s index.html
echo "PASS: bootstrap catalog and digital simulation smoke check"

bash scripts/check-platform.sh

bash scripts/check-interface-budget.sh

if [[ "${1:-all}" != "--platform-only" ]]; then
  bash scripts/check-c01.sh
fi
