# C01 — Original desktop RISC-V processor

The flagship goals remain 16 out-of-order cores, 4 GHz target, 64 MiB shared L3 and RVA23S64 compatibility. This directory starts with a deliberately simple executable reference core. None of those flagship goals are achieved by B0.

## C01-B0: integer execution foundation
Original synthesizable SystemVerilog, single instruction per enabled clock edge, external combinational instruction word at pc, no data bus yet. Reset clears registers and sets PC to 0x80000000. x0 is always zero. On valid instructions, retire pulses for one clock; PC advances or redirects; register writes to x0 are suppressed. instr_valid=0 stalls. Unsupported encodings, misaligned instruction targets and unimplemented instructions latch fault and stop without architectural register or PC mutation; synchronous reset clears fault. Fault is a temporary harness mechanism, not a RISC-V trap implementation. Debug read port is a simulation/inspection interface.

Implemented scope: LUI, AUIPC, JAL, JALR, BEQ/BNE/BLT/BGE/BLTU/BGEU, ADDI/SLTI/SLTIU/XORI/ORI/ANDI/SLLI/SRLI/SRAI, ADD/SUB/SLL/SLT/SLTU/XOR/SRL/SRA/OR/AND. No loads/stores, *W operations, fences, CSR, ECALL/EBREAK semantics, multiplication, atomics, compressed instructions, floating point, vector, interrupts, MMU, privilege or caches. IALIGN=32. No claim of full RV64I compliance.

Source: https://docs.riscv.org/reference/isa/unpriv/rv64.html and https://docs.riscv.org/reference/isa/unpriv/rv32.html . Instruction semantics in the code are independently authored. Testbench uses directed cases and instruction encoders, not official architectural compliance tests.

Run: nix develop .#ci --command bash scripts/check-c01.sh
Acceptance: directed arithmetic, signed/unsigned comparisons, shift encodings, branches and jumps, reset/stall, x0 and illegal/misaligned cases pass; Yosys structural synthesis check succeeds. CI evidence required before marking simulated.

## Subsequent milestones
B1: remaining RV64I integer word operations, byte-addressed load/store interface with precise faults and alignment policy, independent reference model and randomized differential tests.
B2: privilege/CSR/trap and interrupts; boot minimal bare-metal programs.
B3: pipelining, hazards, branch prediction, architectural comparison.
B4: MMU, atomics, extensions, multicore/coherence and Linux bring-up in stages.
B5: out-of-order research, vector execution, timing/power/area tradeoffs and physical design studies.

These phases are a staged execution plan, not promises of compliance or physical frequency. Keep motherboard electrical pinout gated on physical IP and package definitions.

## B0 differential regression (functional simulation passed)
Independent dependency-free Rust semantic stimulus generator plus full-state SystemVerilog comparator. Three deterministic seeds, 4096 legal instructions each, all 32 registers and PC compared after every retirement. Covers 28 operation types; JALR and faults remain directed. The original B0 supports 29 instruction mnemonics (not 31 as previously reported). This is a constrained execution-engine comparison, not a program-fetch simulation, ISA compliance suite or proof. B1 load/store RTL remains gated on passing B0 tests. Run `bash scripts/check-c01-diff.sh` in the CI shell. No results claimed before CI.

## B0 observed evidence
Diagnostic [CI run 47574825923](https://github.com/sguzman/silicra/actions/runs/47574825923), commit ddf0a328: platform checks, 85 directed checks, and all three differential seeds (12,288 retirements, 393,216 register comparisons, PC checked each step) passed. Yosys reached ABC mapping after generic optimization but timed out at 180 seconds. This is a failed synthesis run, not an RTL functional mismatch. Required generic gate synthesis now uses `synth -noabc` with a 360-second limit and structural checks, verified in run 47575599530; ABC generic mapping remains an explicit separately bounded experiment (`bash scripts/check-c01.sh mapping`, or manual workflow dispatch), not included in the default gate. No mapped netlist, area or timing claim. B1 RTL remains gated on generic gate synthesis success; mapping is separately tracked and required for subsequent mapped physical/timing studies. No change to CPU RTL.

## B0 gate closed; B1a implementation
[CI 47575599530](https://github.com/sguzman/silicra/actions/runs/47575599530) passed all required checks, including 15,864 generic cells in Yosys no-ABC synthesis (1.70 user CPU seconds). ABC mapping skipped as intended; still unresolved. Earlier two unbounded runs were cancelled. B1a preserves B0 RTL and adds nine word operations in a separate version: ADDIW, SLLIW, SRLIW, SRAIW, ADDW, SUBW, SLLW, SRLW, SRAW. 38 instruction mnemonics implemented, verification pending. Truncates to 32 bits and sign extends; shift counts mask to 5 bits, illegal funct fields fault. Directed B0 regression plus word edge cases, Rust oracle word mode (37 operation types; JALR directed only), 3 x 4096 retirements and generic synthesis required. Next B1b memory handshake after B1a passes. No load/store, physical mapping or timing claim.

## B1a evidence and B1b implementation
[CI 47578665172](https://github.com/sguzman/silicra/actions/runs/47578665172) passed 149 directed checks, 12,288 differential retirements and 393,216 register comparisons; no-ABC generic synthesis: 17,184 cells, 2.46 user CPU seconds. B1b adds all seven load and four store instructions (49 total instruction mnemonics), single-outstanding registered request, precise alignment/error faults and reset cancellation. Preserves B1a source. New CI reruns B1a directed and randomized ALU tests against B1b, memory directed tests, three seeds of 1024 memory transactions and full-state/byte-array checks, plus generic synthesis. B1b results pending. FENCE, ECALL/EBREAK/traps and all privileged/other extensions remain absent. No ISA compliance or physical timing claim.

## B1b verified; B2a authored
[B2a machine contract](B2-machine-contract.md) records B1b evidence and the machine-only synchronous exception/CSR implementation. B2a CI pending; B1b preserved. Next B2b interrupts and fetched bare-metal program after B2a verification. Full privileged and ISA compliance not claimed.

## B2a verified; B2b authored
[B2b interrupt contract](B2b-interrupt-contract.md) records B2a evidence and new machine IRQ/fetched-program implementation, CI pending. No Linux or complete privileged compliance claim.

## B2b verified; B3a frontend authored
[B3 pipeline contract](B3-pipeline-contract.md) records the verified boot and interrupt evidence and the registered fetch stage; B3a tests and synthesis pending. B2b execution engine unchanged. Next B3b after B3a passes.
