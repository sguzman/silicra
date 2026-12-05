# C01-B1 — proposed executable memory interface

B0 and B1a generic synthesis and simulations passed. B1b RTL and tests are authored; verification pending. Preserve B0 as an immutable functional baseline for comparison. Extend in two steps: B1a RV64I word ops (ADDIW, SLLIW, SRLIW, SRAIW, ADDW, SUBW, SLLW, SRLW, SRAW); B1b loads/stores (LB/LH/LW/LD/LBU/LHU/LWU, SB/SH/SW/SD). Word arithmetic truncates to 32 bits and sign-extends, word shifts mask register amounts to five bits; reserved immediate encodings fault.

## Proposed memory handshake
Single outstanding operation, no cache, MMU or speculation. CPU outputs request valid, write flag, 64-bit byte address, size (log2 bytes), write data (unshifted low bytes); memory returns ready, read data (unshifted low bytes) and error. Request stays stable until a rising clock with valid && ready; this edge is the only completion/side-effect edge. A write commits only on a successful handshake; responder must suppress write effects if error. The CPU must capture pending request metadata and destination if waiting. No independent response channel or pipelining at this stage. Reset cancels an uncompleted request, not a previously committed store. Deassert request on reset and on faults. The instruction source must hold instruction valid/data until retirement or fault; no new instruction accepted while a memory operation waits.

Little-endian memory, naturally aligned accesses only; misaligned or illegal operations fault before requesting memory. On memory error: no destination write, no PC advancement, fault latches; external memory's no-side-effect contract must hold. Loads to x0 still issue memory accesses and may fault; sign/zero extension follows the opcode. Store address uses sign-extended S immediate, load uses I immediate, arithmetic wraps modulo 2^64. Successful operation retires exactly once. Temporary fault harness is not privileged trap architecture.

## Acceptance
- All B0 regressions unchanged.
- Word signed overflow and sign-extension tests, shifts 0/31 and masked register shifts, reserved encoding rejection.
- Loads/stores for each width, byte lanes, little-endian patterns, sign/zero extension, negative offsets, x0 loads, source/destination aliasing.
- Delayed ready, stable request, one store side effect, misalignment/no request, memory error/no retirement, reset during a pending transaction.
- Rust differential oracle extended with independent byte-array memory model and full-state checks; deterministic tests include memory comparisons and reproducible seeds.
- Generic synthesis check; physical DDR5/PCIe and actual motherboard interfaces explicitly not represented by this abstract bus.

Source: https://docs.riscv.org/reference/isa/unpriv/rv64.html . Handshake is an original provisional internal interface, not AXI or a DDR PHY.

Implementation choice: memory request begins after the issue edge (registered request); even an immediately ready responder completes on the next rising edge. Store data uses the full source register; only the low 2^size bytes are significant. Load requests have unspecified write data. Source instruction remains held through completion. B1b is still single-core, no real DDR5 controller.
