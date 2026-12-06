#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rtl=(rtl/c01/c01_b2b.sv rtl/c01/c01_b3a.sv)
for tb in frontend boot; do
  timeout --kill-after=5s 60s iverilog -g2012 -s "b3a_${tb}_tb" -o "$tmp/test" "${rtl[@]}" "simulations/c01/b3a_${tb}_tb.sv"
  timeout --kill-after=5s 60s vvp "$tmp/test" "+rom=simulations/c01/boot.hex" | tee "$tmp/result"
  if [[ "$tb" == frontend ]]; then
    grep -Eq '^PASS: C01-B3a frontend checks=[1-9][0-9]* retirements=8$' "$tmp/result"
  else
    grep -Eq '^PASS: C01-B3a fetched boot retired=30 traps=1 stores=2 cycles=[1-9][0-9]*$' "$tmp/result"
  fi
done
timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b2b.sv rtl/c01/c01_b3a.sv; hierarchy -check -top c01_b3a; synth -noabc -top c01_b3a; check -assert; stat' > "$tmp/synth.log" 2>&1 || { rc=$?; tail -100 "$tmp/synth.log"; exit "$rc"; }
tail -50 "$tmp/synth.log"
echo 'PASS: C01-B3a generic gate synthesis (not physical mapping or timing)'

bash scripts/check-c01-pipeline-trace.sh
