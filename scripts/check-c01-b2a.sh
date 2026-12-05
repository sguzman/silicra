#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rtl=rtl/c01/c01_b2a.sv
timeout --kill-after=5s 60s iverilog -g2012 -s b2a_tb -o "$tmp/traps" "$rtl" simulations/c01/b2a_tb.sv
timeout --kill-after=5s 60s vvp "$tmp/traps" | tee "$tmp/result"
grep -Eq '^PASS: C01-B2a machine trap and CSR checks=[1-9][0-9]*$' "$tmp/result"
# Existing valid-operation ALU and memory differential tests must still pass.
sed 's/c01_b0 dut(\.\*);/wire mem_valid,mem_write; wire [63:0] mem_addr,mem_wdata; wire [1:0] mem_size; wire mem_ready=0,mem_error=0; wire [63:0] mem_rdata=0; c01_b2a dut(.*);/; s/C01-B0 differential/C01-B2a ALU differential/' simulations/c01/b0_diff_tb.sv > "$tmp/alu_tb.sv"
sed 's/c01_b1b dut/c01_b2a dut/; s/C01-B1b differential/C01-B2a memory differential/' simulations/c01/b1b_diff_tb.sv > "$tmp/mem_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b0_diff_tb -o "$tmp/alu" "$rtl" "$tmp/alu_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b1b_diff_tb -o "$tmp/mem" "$rtl" "$tmp/mem_tb.sv"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/reference.rs -o "$tmp/alu_ref"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/memory_reference.rs -o "$tmp/mem_ref"
for seed in 1 20261205 18446744073709551615; do
  "$tmp/alu_ref" "$seed" word > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/alu" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B2a ALU differential steps=4096 registers=131072' "$tmp/result"
  "$tmp/mem_ref" "$seed" > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/mem" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B2a memory differential retirements=1025 transactions=1024 registers=32800 bytes=131200' "$tmp/result"
done
timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b2a.sv; hierarchy -check -top c01_b2a; synth -noabc -top c01_b2a; check -assert; stat' > "$tmp/synth.log" 2>&1 || { rc=$?; tail -100 "$tmp/synth.log"; exit "$rc"; }
tail -35 "$tmp/synth.log"
echo 'PASS: C01-B2a generic gate synthesis (not physical mapping or timing)'
