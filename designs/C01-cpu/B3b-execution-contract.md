# C01-B3b — staged execution contract

Provisional implementation design, not measured performance. B3a must pass before B3b RTL is integrated. Preserve B2b as functional reference and B3a as frontend baseline. The first B3b implementation is an integer/control-flow subset (38 B1a mnemonics); no data memory, interrupts or machine-mode CSR operations in B3b1. Do not claim that this intermediate experimental pipeline supersedes the feature coverage of B2b. Reintroduce memory and machine semantics in B3b2/B3b3.

## Stage boundaries

| Stage | Registered payload | Responsibility |
|---|---|---|
| F | valid, PC, raw instruction | request instruction at fetch PC; predict sequential PC+4 |
| D | valid, PC, raw instruction, decoded operation, source and destination indices, immediate, source-use/write flags | validate encoding; dependency detection and operand capture |
| X | valid, PC, instruction, operands, operation, destination | arithmetic, branch condition and target, exception determination |
| R | valid, original PC, actual next PC, destination/value/write-enable, exception metadata | only architectural update point; emit retire or fault, not both |

Stage names denote functions; use explicit F/D, D/X and X/R registers. R commits X/R at a rising edge. Architectural PC is next unretired PC, distinct from speculative fetch PC. Stable instruction memory supplies fetch_valid/word for current fetch_addr, no asynchronous outstanding fetch response. Backpressure freezes the relevant slot; bubbles carry no architectural effects. Reset sets architectural and fetch PC to 0x80000000 and invalidates all slots.

## Dependency and redirect policy

Start with conservative RAW interlocking. At D issue, compare each actual source index (except x0) against valid older X/R writers and D/X writers; stall D/F until all matching writes have retired. Reads and writes are edge-ordered: with no forwarding, do not sample a register in the same edge that an older writer commits. Avoid false dependencies on immediate fields. x0 never causes a write or dependency. WAW and WAR need no separate scoreboard for in-order retirement. An optional R-to-D bypass, then X-to-D bypass, is a later separately tested optimization.

Resolve taken branches, jumps and exceptions in X, but redirect/flush at R for simple precise ordering. At a redirecting R edge, invalidate every younger F/D and D/X slot and any would-be X/R transfer; discard any simultaneously fetched word and set fetch PC to actual target. R writes a JAL/JALR link exactly once, including if the target equals a previously prefetched PC. Untaken branches retire normally. Illegal encoding or misaligned target must not retire or write a destination. B3b1 uses a latched terminal fault on precise exceptions; subsequent parity phase implements the B2b trap CSRs/IRQ semantics. No wrong-path store or CSR side effects are allowed in later stages.

Priority: reset > R fault/redirect > older stage backpressure > normal stage transfers. Transfer and consume are evaluated using old-state valid bits. A stall holds payload and valid; a consumed slot without replacement invalidates. Invariant: every valid R record corresponds to the oldest not-yet-retired accepted instruction; actual retirement PC equals architectural PC. A fetch miss cannot skip an address. Cycle counters are measurements of simulated cycles only; no GHz estimate.

## Acceptance and measurement

1. Integer/control-flow opcode tests including sign extension, shifts, x0, invalid encodings and aligned/misaligned redirects. Explicit wrong-path poison tests and JALR bit-zero clearing.
2. Dependency cases: back-to-back RAW on either source, rs1=rs2, same-destination chain, x0, false dependency on immediate, branch operands, link register consumer. Record stall counts for independent versus dependent chains.
3. Reusable fetched program retirement trace: compare every post-retirement PC and all 32 GPRs, with and without deterministic fetch stalls. The included independent Rust fixture covers a counted loop, dependencies, untaken branch, JAL/JALR, wrong-path poison, word sign extension and x0. It is not a full ISA suite. B2b/B3a tests establish baseline; B3b must use the same fixture. B1a instruction-stimulus tests will be adapted to an actual fetched stream, including non-sequential control flow.
4. No duplicate/phantom retirement; reset and branch/exception flush simultaneous with fetch and stage transfers. Bounded test time and generic synthesis with structural checks.
5. B3b2 adds a single ordered memory request at oldest stage; no speculative store, stall younger stages until completion/error, forward only after successful load or interlock. Restore all B1b differential memory coverage with fetched programs.
6. B3b3 adds CSR serialization, precise traps and interrupt priority at retirement boundaries, drains/flushes younger instructions, B2b ROM and interrupt parity. Only then compare full B2b capability. Dynamic prediction and forwarding optimizations are subsequent work, not proof of physical frequency.

Report CPI from the same workload and memory/fetch assumptions; distinguish latency, throughput, bubbles and hardware clock timing. Technology mapping, PDK, DDR/PCIe, package, and motherboard electrical implementation remain open.
