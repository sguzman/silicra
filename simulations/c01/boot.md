# B2b fetched program ROM

Hand-encoded machine words, no compiler dependency. Reset PC 0x80000000; handler 0x80000100. Sum 5+4+3+2+1 into x3, store and reload it, enable timer interrupts, service a pending timer interrupt before the next instruction, resume and write completion signature 99. The memory model is a 256-byte test RAM at zero; not the D01 physical map or a firmware image. NOP padding between program and handler.

| Address | Word | Assembly |
|---|---|---|
| 0x80000000 | 08000093 | `addi x1,x0,128` |
| 0x80000004 | 00500113 | `addi x2,x0,5` |
| 0x80000008 | 00000193 | `addi x3,x0,0` |
| 0x8000000c | 002181b3 | `add x3,x3,x2` |
| 0x80000010 | fff10113 | `addi x2,x2,-1` |
| 0x80000014 | fe011ce3 | `bne x2,x0,-8` |
| 0x80000018 | 0030b023 | `sd x3,0(x1)` |
| 0x8000001c | 0000b203 | `ld x4,0(x1)` |
| 0x80000020 | 08000293 | `addi x5,x0,128` |
| 0x80000024 | 30429073 | `csrrw x0,mie,x5` |
| 0x80000028 | 30046073 | `csrsi mstatus,8` |
| 0x8000002c | 02a00313 | `addi x6,x0,42` |
| 0x80000030 | 06300393 | `addi x7,x0,99` |
| 0x80000034 | 0070b423 | `sd x7,8(x1)` |
| 0x80000038 | 0000006f | `jal x0,0` |
| 0x80000100 | 34202573 | `csrrs x10,mcause,x0` |
| 0x80000104 | 341025f3 | `csrrs x11,mepc,x0` |
| 0x80000108 | 00160613 | `addi x12,x12,1` |
| 0x8000010c | 30200073 | `mret` |
