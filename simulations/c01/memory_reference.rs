//! Independent byte-array oracle for aligned load/store transactions.
//! Text vectors contain expected bus metadata, architectural state, and full memory.
use std::io::{self, Write, BufWriter};
fn next(s: &mut u64) -> u64 { *s ^= *s << 13; *s ^= *s >> 7; *s ^= *s << 17; *s }
fn main() -> io::Result<()> {
    let mut seed: u64 = std::env::args().nth(1).unwrap().parse().unwrap();
    assert_ne!(seed,0);
    let mut out=BufWriter::new(io::stdout().lock());
    let mut regs=[0u64;32];
    let mut mem=[0u8;128];
    for (j,v) in mem.iter_mut().enumerate() { *v=(j*73+129) as u8; }
    let mut pc=0x80000000u64;
    // Setup x1 = 64, used as base throughout. All 11 memory opcodes exercised.
    for step in 0..1025 {
        let (insn,request,write,addr,size,data,delay);
        if step==0 {
            insn=0x04000093u32; request=0; write=0; addr=0; size=0; data=0; delay=0;
            regs[1]=64;
        } else {
            let op=(step-1)%11;
            let wr=op>=7;
            let funct=if wr {op-7} else {op};
            size=funct&3;
            let width=1usize<<size;
            addr=(next(&mut seed) as usize % (128/width))*width;
            let off=(addr as i32-64) as u32 & 4095;
            let index=(next(&mut seed)%32) as usize;
            delay=next(&mut seed)%5;
            request=1; write=u32::from(wr);
            if wr {
                insn=((off>>5)<<25)|((index as u32)<<20)|(1<<15)|((funct as u32)<<12)|((off&31)<<7)|0x23;
                data=regs[index];
                mem[addr..addr+width].copy_from_slice(&data.to_le_bytes()[..width]);
            } else {
                // Avoid modifying the constant base register; x0 still exercised.
                let rd=if index==1 {2} else {index};
                insn=(off<<20)|(1<<15)|((funct as u32)<<12)|((rd as u32)<<7)|0x03;
                data=0;
                let mut buf=[0u8;8]; buf[..width].copy_from_slice(&mem[addr..addr+width]);
                let v=u64::from_le_bytes(buf);
                let shift=64-width*8;
                let extended=if funct<4 { (((v<<shift) as i64)>>shift) as u64 } else {v};
                if rd!=0 {regs[rd]=extended;}
            }
        }
        pc+=4;
        write!(out,"{insn:08x} {pc:016x} {request:x} {write:x} {addr:x} {size:x} {data:016x} {delay:x}")?;
        for v in regs { write!(out," {v:016x}")?; }
        for v in mem { write!(out," {v:02x}")?; }
        writeln!(out)?;
    }
    out.flush()
}
