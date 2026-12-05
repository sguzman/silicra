# Campaign roadmap

## B00 — Bootstrap (authorized)
- Repository conventions, Nix toolchain, CI smoke simulation, static catalog and reference diagram.
- Verify repository persistence, CI and Pages publication; do not claim verification before evidence.

## R01 — Desktop motherboard reference study (proposed)
ASUS PRIME B650-PLUS: build an independently drawn architectural model using manufacturer specifications and lawful observations. Model power, memory, storage and interconnect interfaces; distinguish known facts from assumptions. No leaked design files, exact trace reconstruction, or manufacturing clone. A full circuit-level reproduction is outside this campaign.
Acceptance: source ledger, original diagrams, explicit unknowns, dimensional layout concept and clearly scoped simulation where feasible.

## D01 — Original low-voltage rack fan controller (proposed)
Four independent PWM/tachometer fan channels, modeled thermal control and fault behavior, reproducible circuit/logic simulation, KiCad schematic and PCB with ERC/DRC, BOM and 3D export. Begin with low-voltage DC; exclude mains, high-current power distribution and manufacturing until separately approved.
Acceptance: documented requirements, measured simulation results, reviewed component ratings, ERC/DRC evidence, interactive catalog assets. Physical tests are a distinct stage.

## Future candidates (not authorized)
- Storage backplane / management module, PCIe or network interface board.
- Reuse component manifests in device assemblies, rack models and cluster power/bandwidth simulations.
- Later: original accelerator logic, FPGA prototypes and eventually processor architectures.

Each campaign must have an explicit scope and evidence-based stopping point. Do not automatically start a proposed campaign.
