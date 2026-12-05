#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
check() {
  jq -e --slurpfile platform designs/D01-desktop/platform.json '
    . as $c | $platform[0] as $p |
    ($c.cpu.clusters * $c.cpu.cores_per_cluster == $p.cpu.cores) and
    ($c.cpu.l3_mib == $p.cpu.l3_mib) and
    ($c.cpu.clock_target_ps * $p.cpu.clock_target_mhz == 1000000) and
    ($c.memory.capacity_gib == $p.cpu.ddr5_capacity_gib) and
    ($c.memory.reference_population | add == $p.cpu.ddr5_capacity_gib) and
    ($c.memory.alternate_population | add == $p.cpu.ddr5_capacity_gib) and
    ($c.memory.reference_population | length == $c.memory.channels) and
    ($c.memory.alternate_population | length == ($c.memory.channels * $c.memory.slots_per_channel)) and
    ($c.memory.reference_rate_mt_s == $p.cpu.memory_target_mt_s) and
    ($c.pcie.gen == $p.cpu.pcie_baseline_gen) and
    ([$c.pcie.root_ports[].lanes] == [$p.board.links[].lanes]) and
    ([$c.pcie.root_ports[] | range(.lane_start; .lane_start + .lanes)] | sort == [range(0; $p.cpu.pcie_lanes_target)]) and
    ([$c.address_regions[] | select(.name == "DDR5 RAM aperture") | .size_bytes] == [$c.memory.capacity_gib * 1073741824]) and
    ([$c.address_regions[] | select(.name == "PCIe ECAM segment 0") | .size_bytes] == [$c.pcie.ecam_bus_count * 1048576]) and
    (all($c.address_regions[]; .base_bytes >= 0 and .size_bytes > 0 and (.base_bytes + .size_bytes <= pow(2; $c.cpu.physical_address_bits)))) and
    ([$c.address_regions | sort_by(.base_bytes) | . as $r | range(1; length) as $i | ($r[$i-1].base_bytes + $r[$i-1].size_bytes <= $r[$i].base_bytes)] | all) and
    (all($c.power_scenarios[]; .cpu_w > 0 and .gpu_w > 0 and .other_dc_w > 0))
  ' "$1" >/dev/null
}
src=designs/D01-desktop/interface-budget.json
check "$src"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
# Regression tests: deliberately overlapping lanes and memory map must fail.
jq '.pcie.root_ports[1].lane_start = 0' "$src" > "$tmp"
if check "$tmp"; then echo "FAIL: accepted overlapping lanes"; exit 1; fi
jq '.address_regions[1].base_bytes = 0' "$src" > "$tmp"
if check "$tmp"; then echo "FAIL: accepted overlapping address map"; exit 1; fi
jq '.memory.reference_population = [32,32]' "$src" > "$tmp"
if check "$tmp"; then echo "FAIL: accepted wrong RAM capacity"; exit 1; fi
echo "PASS: interface budget and three negative regression tests (architectural only)"
