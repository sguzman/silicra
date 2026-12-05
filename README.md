# Silicra

An experimental hardware engineering laboratory: design, simulate, verify and integrate electronic components, boards, machines, racks and computing facilities.

[Hardware catalog](https://sguzman.github.io/silicra/) · [Roadmap](ROADMAP.md) · [Project state](STATE.md) · [Engineering policy](ENGINEERING.md)

## Toolchain

- Nix development environments (Linux x86_64/aarch64)
- KiCad and ngspice for board-level and analog work
- Icarus Verilog, Verilator and Yosys for digital design
- Rust for custom system-level simulators
- Static HTML/SVG catalog, no npm or external runtime dependencies

```sh
nix develop .#ci --command bash scripts/check.sh
nix develop
```

The pinned nixpkgs revision is in flake.nix. A flake.lock must still be generated and committed using Nix; bootstrap CI is not yet confirmed.

The initial simulation is a toolchain smoke fixture, not a hardware product. No design is represented as fabricated or hardware-tested.

Original project content uses the existing repository license. Third-party reference information retains its respective rights; see ENGINEERING.md.
