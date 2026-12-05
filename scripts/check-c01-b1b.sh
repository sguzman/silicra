#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rtl=rtl/c01/c01_b1b.sv
# Re-run every B1a directed test against the new core, with memory inputs idle.
sed 's/c01_b1a dut(\.\*);/wire mem_valid,mem_write; wire [63:0] mem_addr,mem_wdata; wire [1:0] mem_size; wire mem_ready=0,mem_error=0; wire [63:0] mem_rdata=0; c01_b1b dut(.*);/' simulations/c01/b1a_tb.sv > "$tmp/alu_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b1a_tb -o "$tmp/alu" "$rtl" "$tmp/alu_tb.sv"
timeout --kill-after=5s 60s vvp "$tmp/alu" | tee "$tmp/result"
grep -Fxq 'PASS: C01-B1a directed checks=149' "$tmp/result"
sed 's/c01_b0 dut(\.\*);/wire mem_valid,mem_write; wire [63:0] mem_addr,mem_wdata; wire [1:0] mem_size; wire mem_ready=0,mem_error=0; wire [63:0] mem_rdata=0; c01_b1b dut(.*);/; s/C01-B0 differential/C01-B1b ALU differential/' simulations/c01/b0_diff_tb.sv > "$tmp/alu_diff_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b0_diff_tb -o "$tmp/alu_diff" "$rtl" "$tmp/alu_diff_tb.sv"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/reference.rs -o "$tmp/alu_ref"
for seed in 1 20261205 18446744073709551615; do
  "$tmp/alu_ref" "$seed" word > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/alu_diff" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B1b ALU differential steps=4096 registers=131072' "$tmp/result"
done
timeout --kill-after=5s 60s iverilog -g2012 -s b1b_memory_tb -o "$tmp/memory" "$rtl" simulations/c01/b1b_memory_tb.sv
timeout --kill-after=5s 60s vvp "$tmp/memory" | tee "$tmp/result"
grep -Eq '^PASS: C01-B1b memory directed checks=[1-9][0-9]* transactions=[1-9][0-9]* stores=[1-9][0-9]*$' "$tmp/result"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/memory_reference.rs -o "$tmp/reference"
timeout --kill-after=5s 60s iverilog -g2012 -s b1b_diff_tb -o "$tmp/diff" "$rtl" simulations/c01/b1b_diff_tb.sv
for seed in 1 20261205 18446744073709551615; do
  timeout --kill-after=5s 30s "$tmp/reference" "$seed" > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/diff" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B1b differential retirements=1025 transactions=1024 registers=32800 bytes=131200' "$tmp/result"
done
echo 'PASS: C01-B1b 3072 randomized memory transactions, 393600 memory-byte comparisons'
timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b1b.sv; hierarchy -check -top c01_b1b; synth -noabc -top c01_b1b; check -assert; stat' > "$tmp/synth.log" 2>&1 || { rc=$?; tail -100 "$tmp/synth.log"; exit "$rc"; }
tail -35 "$tmp/synth.log"
echo 'PASS: C01-B1b generic gate synthesis (not physical mapping or timing)'
