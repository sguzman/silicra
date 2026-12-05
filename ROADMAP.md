# Campaign roadmap

## B00 — Bootstrap (authorized)
- Repository conventions, Nix toolchain, CI smoke simulation, static catalog and reference diagram.
- Verify repository persistence, CI and Pages publication; do not claim verification before evidence.

## R01 — Desktop motherboard reference study (proposed)
ASUS PRIME B650-PLUS: build an independently drawn architectural model using manufacturer specifications and lawful observations. Model power, memory, storage and interconnect interfaces; distinguish known facts from assumptions. No leaked design files, exact trace reconstruction, or manufacturing clone. A full circuit-level reproduction is outside this campaign.
Acceptance: source ledger, original diagrams, explicit unknowns, dimensional layout concept and clearly scoped simulation where feasible.

## D01 — Original RISC-V computing motherboard (proposed; scope not selected)
The owner rejected the rack fan controller. The first original hardware should be CPU-centered.
- Option A: original carrier PCB for a commercial RISC-V compute module (Milk-V Mars CM / JH7110 or Sipeed Lichee Module 4A / TH1520). Scope interfaces only after reviewing exact module pinouts, power and lane constraints.
- Option B: original bare-SoC motherboard around an existing RISC-V processor, including memory, power, boot and I/O circuits. Higher complexity; requires a datasheet, package and reference-design feasibility audit first.
- Option C: original CPU RTL and silicon design, deferred unless explicitly selected.
Goal: a reusable compute node suitable for later machines, racks and clusters. Candidate storage, networking and expansion interfaces are not commitments. No chip selection or implementation authorized yet.
Sources: https://milkv.io/docs/mars/compute-module/introduction ; https://wiki.sipeed.com/hardware/en/lichee/th1520/lm4a.html ; https://www.starfivetech.com/en/index.php?s=docs
Proposed deliverables after scope approval: requirements, source ledger, original schematic, KiCad PCB, 3D visualization, interface manifest, bounded simulations, ERC/DRC evidence and documented limitations. No fabricated or physical test claims.

## Future candidates (not authorized)
- Storage backplane / management module, PCIe or network interface board.
- Reuse component manifests in device assemblies, rack models and cluster power/bandwidth simulations.
- Later: original accelerator logic, FPGA prototypes and eventually processor architectures.

Each campaign must have an explicit scope and evidence-based stopping point. Do not automatically start a proposed campaign.
