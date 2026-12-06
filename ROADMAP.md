# Campaign roadmap

## B00 — Bootstrap (authorized)
- Repository conventions, Nix toolchain, CI smoke simulation, static catalog and reference diagram.
- Verify repository persistence, CI and Pages publication; do not claim verification before evidence.

## R01 — Desktop motherboard reference study (proposed)
ASUS PRIME B650-PLUS: build an independently drawn architectural model using manufacturer specifications and lawful observations. Model power, memory, storage and interconnect interfaces; distinguish known facts from assumptions. No leaked design files, exact trace reconstruction, or manufacturing clone. A full circuit-level reproduction is outside this campaign.
Acceptance: source ledger, original diagrams, explicit unknowns, dimensional layout concept and clearly scoped simulation where feasible.

## D01 / C01 — Flagship original RISC-V desktop platform (authorized)
Design a personal graphical desktop, not a server, around a hypothetical original 16-core, 4 GHz-target RISC-V CPU with 128 GiB DDR5 support. Co-design CPU and motherboard interfaces. Earlier K3 study is archived as a historical alternative. Modern desktop connectivity, graphics expansion, Wi-Fi and Bluetooth are required goals.
- [Flagship design contract and gated phases](designs/D01-desktop/flagship.md)
- [Machine-readable platform specification](designs/D01-desktop/platform.json)
- D01-A / C01-A: [interface budget v0.2](designs/D01-desktop/interface-budget.md) defines CPU targets, RAM, lane allocation, address map and power scenarios with automated positive/negative checks. C01-B0 contract and initial integer execution RTL now authored; independent Rust differential regression authored; B0 functional simulations passed; ABC mapping timed out. Generic gate synthesis without ABC passed; mapping separately tracked. B1a word arithmetic verified. [B1 memory contract](designs/C01-cpu/B1-memory-contract.md) drafted; B1b memory suite and generic synthesis passed; [B2a machine-mode exception/CSR foundation](designs/C01-cpu/B2-machine-contract.md) verified; [B2b interrupts and fetched program](designs/C01-cpu/B2b-interrupt-contract.md) verified; [B3a registered fetch frontend](designs/C01-cpu/B3-pipeline-contract.md) authored, verification pending; [B3b execution contract](designs/C01-cpu/B3b-execution-contract.md) and reusable retirement trace authored; physical interfaces remain gated.
- CPU RTL and electrical motherboard implementation are gated; no invented chip pinouts or fabricated performance.
- No server, rack, manufacturing or unrelated campaigns.

## Future candidates (not authorized)
- Storage backplane / management module, PCIe or network interface board.
- Reuse component manifests in device assemblies, rack models and cluster power/bandwidth simulations.
- Later: original accelerator logic, FPGA prototypes and eventually processor architectures.

Each campaign must have an explicit scope and evidence-based stopping point. Do not automatically start a proposed campaign.
