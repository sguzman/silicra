//! Dependency-free semantic stimulus oracle for C01-B0.
//! Generates legal instructions from operations and expected full architectural
//! state independently of the RTL's bit-field decoder. Not a compliance suite.
use std::io::{self, BufWriter, Write};

const STEPS: usize = 4096;
const RESET_PC: u64 = 0x8000_0000;
struct Rng(u64);
impl Rng {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }
}
fn i(imm: u32, rs1: u32, f3: u32, rd: u32) -> u32 {
    ((imm & 0xfff) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | 0x13
}
fn r(f7: u32, rs2: u32, rs1: u32, f3: u32, rd: u32) -> u32 {
    (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | 0x33
}
fn b(offset: i32, rs2: u32, rs1: u32, f3: u32) -> u32 {
    let n = offset as u32;
    (((n >> 12) & 1) << 31) | (((n >> 5) & 63) << 25)
        | (rs2 << 20) | (rs1 << 15) | (f3 << 12)
        | (((n >> 1) & 15) << 8) | (((n >> 11) & 1) << 7) | 0x63
}
fn j(offset: i32, rd: u32) -> u32 {
    let n = offset as u32;
    (((n >> 20) & 1) << 31) | (((n >> 1) & 1023) << 21)
        | (((n >> 11) & 1) << 20) | (n & 0xff000) | (rd << 7) | 0x6f
}
fn main() -> io::Result<()> {
    let word_mode = std::env::args().nth(2).as_deref() == Some("word");
    let seed: u64 = std::env::args().nth(1).expect("decimal seed").parse().expect("u64 seed");
    assert_ne!(seed, 0);
    let mut rng = Rng(seed);
    let mut regs = [0u64; 32];
    let mut pc = RESET_PC;
    let mut out = BufWriter::new(io::stdout().lock());
    // 28 base or 37 word-mode operation types exercised cyclically; randomized operands, including x0,
    // signed immediates and shifts 0..63. JALR and faults remain directed tests.
    for step in 0..STEPS {
        let rd = (rng.next() & 31) as u32;
        let rs1 = (rng.next() & 31) as u32;
        let rs2 = (rng.next() & 31) as u32;
        let a = regs[rs1 as usize];
        let z = regs[rs2 as usize];
        let imm = ((rng.next() & 4095) as i64) - 2048;
        let k = imm as u64;
        let sh = (rng.next() & 63) as u32;
        let rs_sh = (z & 63) as u32;
        let upper = (rng.next() as u32) & 0xfffff000;
        let upper_signed = upper as i32 as i64 as u64;
        let offset = (((rng.next() & 511) as i32) - 256) * 4;
        let mut next_pc = pc.wrapping_add(4);
        let (insn, result) = match step % if word_mode { 37 } else { 28 } {
            0 => (upper | (rd << 7) | 0x37, Some(upper_signed)),
            1 => (upper | (rd << 7) | 0x17, Some(pc.wrapping_add(upper_signed))),
            2 => (i(imm as u32, rs1, 0, rd), Some(a.wrapping_add(k))),
            3 => (i(imm as u32, rs1, 2, rd), Some(u64::from((a as i64) < imm))),
            4 => (i(imm as u32, rs1, 3, rd), Some(u64::from(a < k))),
            5 => (i(imm as u32, rs1, 4, rd), Some(a ^ k)),
            6 => (i(imm as u32, rs1, 6, rd), Some(a | k)),
            7 => (i(imm as u32, rs1, 7, rd), Some(a & k)),
            8 => (i(sh, rs1, 1, rd), Some(a << sh)),
            9 => (i(sh, rs1, 5, rd), Some(a >> sh)),
            10 => (i(0x400 | sh, rs1, 5, rd), Some(((a as i64) >> sh) as u64)),
            11 => (r(0, rs2, rs1, 0, rd), Some(a.wrapping_add(z))),
            12 => (r(0x20, rs2, rs1, 0, rd), Some(a.wrapping_sub(z))),
            13 => (r(0, rs2, rs1, 1, rd), Some(a << rs_sh)),
            14 => (r(0, rs2, rs1, 2, rd), Some(u64::from((a as i64) < (z as i64)))),
            15 => (r(0, rs2, rs1, 3, rd), Some(u64::from(a < z))),
            16 => (r(0, rs2, rs1, 4, rd), Some(a ^ z)),
            17 => (r(0, rs2, rs1, 5, rd), Some(a >> rs_sh)),
            18 => (r(0x20, rs2, rs1, 5, rd), Some(((a as i64) >> rs_sh) as u64)),
            19 => (r(0, rs2, rs1, 6, rd), Some(a | z)),
            20 => (r(0, rs2, rs1, 7, rd), Some(a & z)),
            op @ 21..=26 => {
                let (f3, take) = match op {
                    21 => (0, a == z),
                    22 => (1, a != z),
                    23 => (4, (a as i64) < (z as i64)),
                    24 => (5, (a as i64) >= (z as i64)),
                    25 => (6, a < z),
                    _ => (7, a >= z),
                };
                if take { next_pc = pc.wrapping_add(offset as i64 as u64); }
                (b(offset, rs2, rs1, f3), None)
            }
            28 => (i(imm as u32, rs1, 0, rd) | 8, Some((a as u32).wrapping_add(k as u32) as i32 as i64 as u64)),
            29 => (i(sh & 31, rs1, 1, rd) | 8, Some(((a as u32) << (sh & 31)) as i32 as i64 as u64)),
            30 => (i(sh & 31, rs1, 5, rd) | 8, Some(((a as u32) >> (sh & 31)) as i32 as i64 as u64)),
            31 => (i(0x400 | (sh & 31), rs1, 5, rd) | 8, Some(((a as i32) >> (sh & 31)) as i64 as u64)),
            32 => (r(0, rs2, rs1, 0, rd) | 8, Some((a as u32).wrapping_add(z as u32) as i32 as i64 as u64)),
            33 => (r(0x20, rs2, rs1, 0, rd) | 8, Some((a as u32).wrapping_sub(z as u32) as i32 as i64 as u64)),
            34 => (r(0, rs2, rs1, 1, rd) | 8, Some(((a as u32) << (rs_sh & 31)) as i32 as i64 as u64)),
            35 => (r(0, rs2, rs1, 5, rd) | 8, Some(((a as u32) >> (rs_sh & 31)) as i32 as i64 as u64)),
            36 => (r(0x20, rs2, rs1, 5, rd) | 8, Some(((a as i32) >> (rs_sh & 31)) as i64 as u64)),
            _ => {
                next_pc = pc.wrapping_add(offset as i64 as u64);
                (j(offset, rd), Some(pc.wrapping_add(4)))
            }
        };
        if rd != 0 {
            if let Some(v) = result { regs[rd as usize] = v; }
        }
        pc = next_pc;
        write!(out, "{insn:08x} {pc:016x}")?;
        for v in regs { write!(out, " {v:016x}")?; }
        writeln!(out)?;
    }
    out.flush()
}
