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
