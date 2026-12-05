#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
jq -e '
  . as $p |
  ($p.cpu.cores == 16) and
  ($p.cpu.ddr5_capacity_gib == 128) and
  ($p.cpu.memory_channels * $p.cpu.data_bits_per_channel * $p.cpu.memory_target_mt_s / 8000 == 102.4) and
  ([$p.board.links[].lanes] | add == $p.cpu.pcie_lanes_target) and
  ([$p.board.links[] | select(.name | startswith("NVMe"))] | length == 4) and
  all($p.board.links[]; .gen <= $p.cpu.pcie_baseline_gen) and
  ($p.cpu.status == "hypothetical")
' designs/D01-desktop/platform.json >/dev/null
test -s docs/assets/d01-flagship.svg
echo "PASS: D01 architectural budget consistency (not physical validation)"
