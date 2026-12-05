# Campaign roadmap

## B00 — Bootstrap (authorized)
- Repository conventions, Nix toolchain, CI smoke simulation, static catalog and reference diagram.
- Verify repository persistence, CI and Pages publication; do not claim verification before evidence.

## R01 — Desktop motherboard reference study (proposed)
ASUS PRIME B650-PLUS: build an independently drawn architectural model using manufacturer specifications and lawful observations. Model power, memory, storage and interconnect interfaces; distinguish known facts from assumptions. No leaked design files, exact trace reconstruction, or manufacturing clone. A full circuit-level reproduction is outside this campaign.
Acceptance: source ledger, original diagrams, explicit unknowns, dimensional layout concept and clearly scoped simulation where feasible.

## D01 — Original RISC-V desktop computer (desktop-first; architecture undecided)
Owner explicitly wants a personal desktop, NOT a server, compute node or rack. The first original PCB is intended to be a desktop motherboard around an existing RISC-V CPU/SoC, not an original CPU.
- Evaluate desktop-capable RISC-V SoCs and compute modules, including documentation, Linux desktop support, graphics/display, memory and expansion.
- Compare bare-SoC motherboard versus module carrier as implementation choices, not different end uses.
- Candidate desktop requirements: interactive Linux graphical environment, monitor outputs, keyboard/mouse, USB, audio, local SSD storage, networking, power supply, cooling and standard chassis compatibility. Exact interfaces, form factor, discrete GPU support and performance targets require feasibility evidence and owner agreement.
- No server optimization, headless-first design, clustering or rack work in D01.
- Deliverables after architecture selection: requirements and source ledger, original electrical schematic, KiCad PCB, 3D visual model, desktop assembly concept, bounded simulations, ERC/DRC evidence and explicit limitations. No fabrication or physical validation claims.
- Preliminary feasibility survey complete: [D01 report](designs/D01-desktop/feasibility.md). K3-CoM260 carrier is the recommended candidate, not an approved architecture; bare-SoC remains an option. Next: resolve module pin/lane and power constraints and settle architecture before schematic.

## Future candidates (not authorized)
- Storage backplane / management module, PCIe or network interface board.
- Reuse component manifests in device assemblies, rack models and cluster power/bandwidth simulations.
- Later: original accelerator logic, FPGA prototypes and eventually processor architectures.

Each campaign must have an explicit scope and evidence-based stopping point. Do not automatically start a proposed campaign.
