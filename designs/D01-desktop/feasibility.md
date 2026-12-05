# D01 — Desktop processor feasibility, 2026-12-05

Scope: personal graphical RISC-V Linux desktop, not a server. This is a source-based preliminary survey, not a selection approval, circuit design, performance test or manufacturing assessment.

| Candidate | General CPU | Memory | Expansion | Assessment |
|---|---|---|---|---|
| SpacemiT K3 | 8 out-of-order X100, up to 2.4 GHz | 64-bit LPDDR5-6400, up to 32 GB | 8 SoC PCIe Gen3 lanes across 5 controllers | Lead candidate; module datasheet and reference kit available |
| ESWIN EIC7700X | 4 P550, 1.4 GHz on Premier P550 | 16/32 GB LPDDR5 on reference platform | Gen3 x4 in mechanical x16 slot on reference platform | Strong desktop I/O reference, alternative if discrete GPU is prioritized; public schematic links are not a redistribution license |
| SpacemiT K1 | 8 X60 | LPDDR4X | Gen2 | Prior-generation Mini-ITX precedent |
| StarFive JH7110 | 4 U74 | LPDDR4 | Two Gen2 x1 controllers | Documentation-rich but expansion constrained |

## Recommended path for review
K3-CoM260 module carrier in a provisional Mini-ITX (170 x 170 mm) envelope. Module contains processor and LPDDR5; no DIMM expansion. Prefer 32 GB variant for desktop use if supported and available. Original carrier should provide native display output, NVMe, keyboard/mouse USB, audio, networking, enclosure front-panel controls and cooling. PCIe add-in GPU is a stretch goal, not a compatibility claim. Bare-SoC implementation remains an alternative; its memory routing, power sequencing, package escape and procurement need separate review.

## First interface audit
- K3 silicon vendor claims 8 CPU cores plus 8 distinct AI cores, 32 GB maximum RAM, 51.2 GB/s theoretical memory throughput (6400 MT/s x 64 bits / 8), integrated GPU and two 4K60 display pipelines. Not all SoC signals reach the module.
- CoM260 datasheet v1.2 (2026-07-10) identifies 260-pin 0.5 mm connector, 69.6 x 45 mm module, 8/16/32 GB ordering options, DisplayPort 1.2, PCIe 3.0, USB and I2S. The connector is NOT electrically compatible with a DDR4 SODIMM.
- Reference kit guide v2.0 lists DP 1.2 4K60, two M-key connectors, USB-A, Wi-Fi, gigabit Ethernet and Ubuntu/Bianbu; its solution block lists 7 PCIe lanes despite the module summary's 8. Resolve pin-level allocation and shared PHYs before committing to any lane split. No dual external monitor or GPU compatibility promise.
- Power: module revision note requires 12–20 V operation and 3.3 V MODULE_ID before main power; hold external signals low until reset/power requirements are met. Exact standby sequencing, input tolerance, regulator sizing, protection and connector choice require detailed design. No live testing.
- Audio: evaluate I2S codec versus USB audio; analog output not assumed.
- Linux: Ubuntu installation instructions for existing boards, not for our custom PCB. Display support remains under active upstream development; graphics acceleration, suspend, desktop stability and RISC-V software availability require tests. No equivalence to x86 desktop performance claimed.

## Gates before schematic
1. Agree module carrier versus bare SoC and form factor.
2. Audit exact connector pinout, conflicting lane counts, electrical limits, boot requirements and mechanical keepouts; record source revision and traceable net names.
3. Produce proposed interface allocation, supply sequencing and measurable requirements; reject conflicts before drawing circuits.
4. Then independently author KiCad schematic, PCB, 3D assets, checks and bounded simulations. ERC/DRC do not prove high-speed signal integrity or physical function.

## Source ledger (accessed 2026-12-05)
- K3 silicon datasheet: https://github.com/spacemit-com/docs-chip/blob/main/en/key_stone/k3/k3_docs/k3_ds.md
- K3 overview: https://github.com/spacemit-com/docs-chip/blob/main/en/key_stone/k3/k3_docs/root_overview.md
- Module datasheet: https://docs.bit-brick.com/docs/k3_com260/com260_ds
- Reference kit guide: https://docs.bit-brick.com/docs/k3_com260/com260_user_guide
- Hardware resources index: https://docs.bit-brick.com/docs/k3_com260/com260_hw_resources (linked artifacts not yet audited)
- Ubuntu installation: https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/
- Upstream display patch discussion: https://lists.infradead.org/pipermail/linux-riscv/2026-August/096371.html
- P550 reference: https://www.sifive.com/development-platforms/hifive-premier-p550
- K1 Mini-ITX reference: https://milkv.io/jupiter
- JH7110 reference: https://docs.u-boot-project.org/en/v2026.04/board/starfive/visionfive2.html
- Fedora board survey: https://fedoraproject.org/wiki/Architectures/RISC-V/Hardware

No vendor CAD or artwork copied. Availability, licenses, discrete graphics, exact lane allocation and board-level power are open.
