#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
stage="${1:-all}"
case "$stage" in all|directed|differential|synthesis|mapping) ;; *) echo "Unknown C01 check: $stage" >&2; exit 2;; esac
if [[ "$stage" == all || "$stage" == directed ]]; then
  echo "BEGIN: C01-B0 directed compilation"
  timeout --kill-after=5s 60s iverilog -g2012 -s b0_tb -o "$tmp/b0" rtl/c01/c01_b0.sv simulations/c01/b0_tb.sv
  echo "BEGIN: C01-B0 directed simulation"
  timeout --kill-after=5s 60s vvp "$tmp/b0" | tee "$tmp/result"
  grep -Eq '^PASS: C01-B0 directed checks=[1-9][0-9]*$' "$tmp/result"
fi
if [[ "$stage" == all || "$stage" == differential ]]; then
  bash scripts/check-c01-diff.sh
fi
if [[ "$stage" == all || "$stage" == synthesis ]]; then
  echo "BEGIN: C01-B0 generic gate synthesis (no ABC mapping)"
  timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b0.sv; hierarchy -check -top c01_b0; proc; opt; check -assert; synth -noabc -top c01_b0; check -assert; stat' > "$tmp/synthesis.log" 2>&1 || { rc=$?; tail -100 "$tmp/synthesis.log"; echo "Synthesis exit status: $rc" >&2; exit "$rc"; }
  tail -35 "$tmp/synthesis.log"
  echo "PASS: C01-B0 generic gate synthesis and structural checks (no ABC mapping or physical timing)"
fi

# Explicit, separately bounded mapping experiment; never implied by default checks.
if [[ "$stage" == mapping ]]; then
  echo "BEGIN: C01-B0 ABC generic technology mapping"
  timeout --kill-after=10s 600s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b0.sv; synth -top c01_b0; check -assert; stat' > "$tmp/mapping.log" 2>&1 || { rc=$?; tail -100 "$tmp/mapping.log"; echo "Mapping exit status: $rc" >&2; exit "$rc"; }
  tail -35 "$tmp/mapping.log"
  echo "PASS: C01-B0 ABC generic mapping (not physical timing)"
fi

if [[ "$stage" == all ]]; then
  bash scripts/check-c01-b1a.sh
  bash scripts/check-c01-b1b.sh
  bash scripts/check-c01-b2a.sh
  bash scripts/check-c01-b2b.sh
  bash scripts/check-c01-b3a.sh
fi
