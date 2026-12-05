# D01 / C01 — Flagship RISC-V desktop platform

Authorized 2026-12-05: owner wants a high-end personal desktop motherboard built around the previously discussed hypothetical 16-core Silicra RISC-V CPU, supporting its entire memory target, leading PCIe and modern desktop features including Wi-Fi and Bluetooth. This supersedes the K3 carrier recommendation; the prior survey remains historical. No server/rack work, hardware purchase or fabrication.

## Architecture contract v0.1
The [machine-readable specification](platform.json) is a **proposal-level interface contract**, not an implemented processor, pinout or released product. CPU target: 16 RV64 out-of-order cores, 4 GHz, 64 MiB shared L3, 128 GiB addressable DDR5, 48 proposed PCIe lanes. Two 64-bit data channels at DDR5-6400 yield 102.4 GB/s raw theoretical transfer capacity; no sustained performance claim. Four DIMM positions proposed with 2 x 64 GiB target population; four-slot topology and 2DPC rates require controller, package and SI validation. Do not assume 4 DIMMs can run at 6400 MT/s.

ATX 305 x 244 mm design envelope; discrete GPU x16, secondary expansion x8, four dedicated M.2 x4, I/O aggregation x8 = 48 lanes. No lane multiplexing claimed. PCIe Gen5 is the provisional baseline, Gen7 a research objective (7.0 released June 2025; 7.1 listed September 2026). Gen7 root complexes, SerDes, package, connectors, protocol compliance and channel validation are unresolved; a Gen5 design cannot simply be relabeled Gen7. Raw Gen5 x16 theoretical one-way payload after 128b/130b encoding is 63.015 GB/s before transaction overhead. Downstream I/O aggregate shares its x8 uplink; no full simultaneous line-rate guarantee.

Wi-Fi 7 replaceable E-key module with PCIe and USB Bluetooth transport; module and Linux RISC-V support TBD. Bluetooth 7.0 standard exists, not a module availability or compatibility assertion. USB4 80 Gbps controller, 10 GbE, audio, USB-A/C, front-panel controls and cooling headers are proposed. Display via discrete GPU; DP 2.1-class target depends on GPU firmware, driver and graphics-stack support. No integrated display PHY assumed. OpenSBI and U-Boot/UEFI-compatible boot path are goals, not tested software.

## Execution phases
1. D01-A / C01-A: requirements, bandwidth/lane budget, memory topology, power envelope alternatives and CPU/board boundary. Acceptance: internally consistent, versioned interface contract, conceptual architecture and automated budget checks.
2. C01-B: incremental CPU RTL, start with one verifiable RV64 core; compare reference architectures (XiangShan as a study, not selected IP). Instruction tests, privileged mode, MMU, interrupts, multicore/coherence, cache and benchmark milestones. Use synthesis and timing models to investigate 250 ps clock period. Avoid promising 4 GHz; predictive ASAP7 is not a fabrication process.
3. D01-B: package/socket, memory controller, PCIe and chipset architecture. Gate actual net-level PCB work on electrical interface definitions, controller/PHY IP availability and licensing, sequencing, power and pinout. Create explicit behavioral stubs if IP is unavailable, labeled abstract.
4. D01-C: original KiCad conceptual floorplan then electrical schematic and PCB only for defined interfaces; visual schematics, 3D model, BOM for known parts, ERC/DRC and bounded simulations. No invented pinout or claim of manufacturable PCB.
5. D01-D: desktop assembly, firmware and system-level simulation; benchmark and validation report, site assets. Physical compliance/fabrication excluded.

Stop and report any gate that cannot be met. A functional architectural simulator is not physical validation. Board concept can proceed in parallel with CPU exploration, but full electrical routing must wait for interface definitions. Do not automatically expand to unrelated hardware.

## Sources
- https://pcisig.com/specifications
- https://pcisig.com/specifications/pcie-70-specification-version-03-now-available-members
- https://investors.micron.com/news/press-release/2024/Micron-Fuels-New-Wave-of-AI-PCs-With-Launch-of-Ultra-Fast-Clock-Driver-DDR5-Memory-Portfolio-10-15-2024/default.aspx
- https://usb.org/usb4
- https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Core_v7.0/out/en/index-en.html
- https://www.displayport.org/faq/
- https://www.intel.com/content/www/us/en/products/sku/234444/intel-wifi-7-be202/specifications.html (example Wi-Fi 7 + Bluetooth module technology; not a selected or RISC-V-qualified component)
- https://github.com/OpenXiangShan/XiangShan
- https://github.com/The-OpenROAD-Project/OpenROAD
- https://github.com/The-OpenROAD-Project/asap7

No third-party CAD copied. Specifications other than user-requested purpose/features and earlier CPU targets are provisional design decisions.

## Subsequent contract refinement
[Interface budget v0.2](interface-budget.md) and [machine-readable parameters](interface-budget.json) refine logical CPU/memory/PCIe/physical-address and power assumptions without changing the approved desktop goals. Original v0.1 remains the platform baseline; physical interfaces remain unimplemented.
