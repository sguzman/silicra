# Project state

2026-12-05: B00 bootstrap authorized. Initial repository contains MIT license, README and gitignore. User enabled GitHub Pages.

This bootstrap changes the documentation, tooling, starter smoke simulation and catalog; R01 and D01 are proposals only. No board has been designed or physically tested. The reference block diagram is conceptual and is not an ASUS schematic.

Pending verification: Nix lock generation, CI execution and Pages publication. The connector cannot read the Pages settings endpoint; the root redirect and docs/index.html support either common branch source on main. If Pages uses Actions, configure deployment separately only when required.

Resume by checking the main branch and Actions runs, completing B00 verification, then obtain the user's choice of first hardware campaign. No human QA required before verification unless Pages configuration needs correction.

2026-12-05 follow-up: Owner rejected D01 rack fan controller and prefers a CPU-centered original design, possibly RISC-V. D01 proposal replaced with module-carrier versus bare-SoC choices; exact processor and campaign scope remain open. R01 remains proposed. Bootstrap commit bb4c44dcbbc351a0c34d237931dfa10858da052b verified on main; Actions run 47565338914 observed queued. Pages and Nix execution still unverified.

2026-12-05 correction: D01 is explicitly a personal RISC-V desktop PC, not a server or rack compute node. Supersedes prior compute-node framing. Prioritize graphical desktop Linux, display, user peripherals, audio, local storage and desktop enclosure/expansion. Processor, form factor and bare-SoC versus module implementation remain undecided. Do not redirect D01 toward servers. Rack/facility designs are deferred.
