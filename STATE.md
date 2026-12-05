# Project state

2026-12-05: B00 bootstrap authorized. Initial repository contains MIT license, README and gitignore. User enabled GitHub Pages.

This bootstrap changes the documentation, tooling, starter smoke simulation and catalog; R01 and D01 are proposals only. No board has been designed or physically tested. The reference block diagram is conceptual and is not an ASUS schematic.

Pending verification: Nix lock generation, CI execution and Pages publication. The connector cannot read the Pages settings endpoint; the root redirect and docs/index.html support either common branch source on main. If Pages uses Actions, configure deployment separately only when required.

Resume by checking the main branch and Actions runs, completing B00 verification, then obtain the user's choice of first hardware campaign. No human QA required before verification unless Pages configuration needs correction.

2026-12-05 follow-up: Owner rejected D01 rack fan controller and prefers a CPU-centered original design, possibly RISC-V. D01 proposal replaced with module-carrier versus bare-SoC choices; exact processor and campaign scope remain open. R01 remains proposed. Bootstrap commit bb4c44dcbbc351a0c34d237931dfa10858da052b verified on main; Actions run 47565338914 observed queued. Pages and Nix execution still unverified.

2026-12-05 correction: D01 is explicitly a personal RISC-V desktop PC, not a server or rack compute node. Supersedes prior compute-node framing. Prioritize graphical desktop Linux, display, user peripherals, audio, local storage and desktop enclosure/expansion. Processor, form factor and bare-SoC versus module implementation remain undecided. Do not redirect D01 toward servers. Rack/facility designs are deferred.

2026-12-05: D01 desktop processor survey persisted in designs/D01-desktop/feasibility.md. K3-CoM260 is preliminary lead; proposed Mini-ITX carrier and 32 GB are not owner-approved commitments. Exact lanes, power and GPU compatibility unresolved. Bootstrap smoke CI passed for f4e39b6 (run 47568707109); no committed lockfile, Pages URL could not be opened via web tool, deployment unverified. Continue with D01 feasibility constraints; no implementation or server work.

2026-12-05: owner authorized flagship D01 around hypothetical C01 CPU described in prior turn, superseding K3 carrier. Initial architecture contract, visual and machine-readable budget checker added. Provisional ATX, 48 PCIe lanes, Gen5 baseline/Gen7 study, 2-channel DDR5-6400 128 GiB, Wi-Fi 7, Bluetooth, USB4, 10 GbE and 4 NVMe. None electrically verified. Next: check latest CI, then D01-A/C01-A interface feasibility and CPU reference/RTL plan. Do not design net-level socket until package and pinout defined. Previous CI run 47569537451 passed. Pages remains unverified; lockfile absent.

2026-12-05: D01-A/C01-A interface budget v0.2 committed: RVA23S64 target, four clusters, caches/vector target, 40-bit physical address map, explicit 48-lane port ranges, 128 GiB population and illustrative DC scenarios. Prior architecture CI 47571318233 passed. Added check-interface-budget.sh including three negative regressions; new CI unverified until observed. Next: minimal CPU execution contract and RTL staged plan, not physical pinouts. Pages and lockfile still unverified.

2026-12-05: interface budget CI 47571696606 passed. C01-B0 initial original RTL, directed testbench, synthesis check and staged execution contract committed. Latest CI pending; no physical timing/compliance claim. Resume by verifying B0 CI/logs and correcting failures; then B1 RV64I word operations and data-memory interfaces. Motherboard electrical design remains gated. Pages and lockfile still unverified.

2026-12-05: original B0 CI run 47573333533 remained in progress at last observation. Added independent Rust semantic stimulus oracle and full-register/PC differential test harness (3 seeds x 4096 steps), integrated with existing B0 CI. No new processor RTL or measured results yet. Next inspect both CI runs, correct failures if any, then proceed B1 word operations and load/store interface. Correct B0 instruction count: 29. No hardware timing claims.

2026-12-05: At 22:04 UTC both B0 runs 47573333533 and 47573739458 were still in the combined Nix/test step; job logs returned BlobNotFound. No simulator/synthesis failure confirmed. Local container has no HDL tools or Rust; apt update failed DNS. Added separate bounded CI stages for environment realization, platform, directed simulation, differential simulation and synthesis, with command-level timeouts and stage markers. Local default check still runs all stages. No RTL changes and no B0 pass claim. Next inspect the existing and diagnostic runs; only fix a demonstrated problem, then B1. Do not repeatedly resubmit unchanged jobs.
