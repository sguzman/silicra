# D01-A / C01-A — Interface budget v0.2

Status: analytical architecture contract, not an electrical specification or CPU implementation. See [machine-readable data](interface-budget.json). The owner's 16-core, 4 GHz, 128 GiB desktop goal is preserved. All new microarchitecture, address-map and power assumptions are provisional engineering decisions.

## CPU and memory
RVA23S64 is the long-term compliance target; no compliance claim. Start with RV64I instruction-level implementation and build upward; vector, hypervisor, privileged mode, MMU, interrupts and coherent multicore are separate milestones. Four clusters of four cores, private 32 KiB instruction and 32 KiB data L1, private 1 MiB L2, 64 MiB shared L3, 256-bit vector register length target. Total proposed cache capacity 81 MiB (1 MiB L1 + 16 MiB L2 + 64 MiB L3), before tags, ECC and coherence metadata. Coherence topology and queue sizes TBD. 4 GHz = 250 ps; timing is not established. Sv48 virtual memory and 40-bit physical addressing are design targets; implement AIA interrupt delivery and RISC-V IOMMU for DMA isolation. Sources: https://docs.riscv.org/reference/rva23/rva23-profiles.html ; https://docs.riscv.org/reference/aia/v1.0/intro.html ; https://docs.riscv.org/reference/iommu/index.html .

Two channels x 64 data bits x 6400 MT/s = 102.4 GB/s raw theoretical maximum. 128 GiB reference population 2 x 64 GiB, alternate 4 x 32 GiB. Neither DIMM compatibility nor the reference rate is verified; 2DPC rate intentionally unspecified. Training, rank limits, trace topology, controller/PHY and package remain unresolved.

## PCIe Gen5 budget
32 GT/s x 128/130 / 8 = 3.93846 GB/s per lane per direction before transaction overhead. Seven non-overlapping logical root ports: x16 GPU (63.015), x8 expansion (31.508), four x4 NVMe (15.754 each), x8 I/O (31.508). Total 189.046 GB/s in one direction across all 48 lanes; this is greater than the raw DRAM capacity of 102.4 GB/s, so simultaneous memory-bound line-rate traffic cannot be assumed. Not all transfers necessarily use DRAM. Gen7 remains a research target, not a capability. I/O switch/controller selection and lane mapping below the x8 uplink remain open.

## Physical address map (abstract)
All regions half-open [base,end), byte addressed. 40-bit physical address target covers 1 TiB; no socket pins or real device registers assigned. Reserved ranges are placeholders. ECAM uses a provisional single 256-bus segment. PCIe high MMIO aperture supports future large BAR allocations; actual BAR/resource allocation is firmware work. RAM begins at 2 GiB, not address zero. Unlisted space is unmapped/reserved.

| Region | Start | End (exclusive) |
|---|---|---|
| boot and platform control reserved | 0x0 | 0x10000000 |
| reserved low platform space | 0x10000000 | 0x40000000 |
| PCIe ECAM segment 0 | 0x40000000 | 0x50000000 |
| PCIe low MMIO | 0x50000000 | 0x80000000 |
| DDR5 RAM aperture | 0x80000000 | 0x2080000000 |
| PCIe high MMIO | 0x4000000000 | 0x8000000000 |

## Power design scenarios (illustrative, not measured)
| Scenario | CPU | GPU | Other DC | Total DC | With 25% headroom |
|---|---:|---:|---:|---:|---:|
| moderate | 125 W | 250 W | 75 W | 450 W | 563 W |
| enthusiast | 170 W | 350 W | 90 W | 610 W | 763 W |
| stress envelope | 230 W | 450 W | 110 W | 790 W | 988 W |
CPU power values are exploration inputs, not TDP estimates. Other DC includes board, memory, storage, fans and conversion losses as a lumped allowance. Headroom is illustrative, not PSU certification, connector selection or transient analysis. CPU package rail voltages, current limits, VRM topology, thermals and real workload measurements remain undefined. No live testing.

## Gate disposition
Architecture budget can be mechanically checked, but physical interface feasibility remains open: DDR5 and PCIe licensed or open controller/PHY selection, Gen7 feasibility, package and pinout, power sequencing, chipset/IO aggregation, and graphics/firmware compatibility. Next: define an executable minimal CPU contract (RV64I subset milestone with tests and explicit unsupported instructions), then start incremental RTL. Keep motherboard pin-level work blocked until electrical definitions exist. No server scope.
