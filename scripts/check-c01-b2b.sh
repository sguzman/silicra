#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rtl=rtl/c01/c01_b2b.sv
for tb in irq boot; do
  timeout --kill-after=5s 60s iverilog -g2012 -s "b2b_${tb}_tb" -o "$tmp/test" "$rtl" "simulations/c01/b2b_${tb}_tb.sv"
  timeout --kill-after=5s 60s vvp "$tmp/test" "+rom=simulations/c01/boot.hex" | tee "$tmp/result"
  grep -Eq "^PASS: C01-B2b (interrupt checks=|fetched boot retired=)" "$tmp/result"
done
# Re-run B2a exception checks and existing full-state ALU/memory regressions on B2b
# with IRQ inputs tied low, without modifying B2a source or original tests.
sed 's/c01_b2a dut(\.\*);/wire irq_software=0,irq_timer=0,irq_external=0; c01_b2b dut(.*);/' simulations/c01/b2a_tb.sv > "$tmp/trap_tb.sv"
sed 's/c01_b0 dut(\.\*);/wire irq_software=0,irq_timer=0,irq_external=0; wire mem_valid,mem_write; wire [63:0] mem_addr,mem_wdata; wire [1:0] mem_size; wire mem_ready=0,mem_error=0; wire [63:0] mem_rdata=0; c01_b2b dut(.*);/; s/C01-B0 differential/C01-B2b ALU differential/' simulations/c01/b0_diff_tb.sv > "$tmp/alu_tb.sv"
sed 's/c01_b1b dut(\.\*);/wire irq_software=0,irq_timer=0,irq_external=0; c01_b2b dut(.*);/; s/C01-B1b differential/C01-B2b memory differential/' simulations/c01/b1b_diff_tb.sv > "$tmp/mem_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b2a_tb -o "$tmp/trap" "$rtl" "$tmp/trap_tb.sv"
timeout --kill-after=5s 60s vvp "$tmp/trap" | tee "$tmp/result"
grep -Fxq 'PASS: C01-B2a machine trap and CSR checks=155' "$tmp/result"
timeout --kill-after=5s 60s iverilog -g2012 -s b0_diff_tb -o "$tmp/alu" "$rtl" "$tmp/alu_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b1b_diff_tb -o "$tmp/mem" "$rtl" "$tmp/mem_tb.sv"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/reference.rs -o "$tmp/alu_ref"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/memory_reference.rs -o "$tmp/mem_ref"
for seed in 1 20261205 18446744073709551615; do
  "$tmp/alu_ref" "$seed" word > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/alu" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B2b ALU differential steps=4096 registers=131072' "$tmp/result"
  "$tmp/mem_ref" "$seed" > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/mem" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B2b memory differential retirements=1025 transactions=1024 registers=32800 bytes=131200' "$tmp/result"
done
timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b2b.sv; hierarchy -check -top c01_b2b; synth -noabc -top c01_b2b; check -assert; stat' > "$tmp/synth.log" 2>&1 || { rc=$?; tail -100 "$tmp/synth.log"; exit "$rc"; }
tail -35 "$tmp/synth.log"
echo 'PASS: C01-B2b generic gate synthesis (not physical mapping or timing)'
