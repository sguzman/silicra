//! Independent authored fetched-program fixture, not an instruction decoder.
use std::{fs::File, io::{self, Write, BufWriter}};
const BASE:u64=0x8000_0000;
fn i(imm:i32,s:u32,f:u32,d:u32,op:u32)->u32 {
    (((imm as u32)&4095)<<20)|(s<<15)|(f<<12)|(d<<7)|op
}
fn r(b:u32,a:u32,d:u32)->u32 {(b<<20)|(a<<15)|(d<<7)|0x33}
fn b(off:i32,b:u32,a:u32)->u32 {
    let n=off as u32;
    (((n>>12)&1)<<31)|(((n>>5)&63)<<25)|(b<<20)|(a<<15)|(1<<12)
        |(((n>>1)&15)<<8)|(((n>>11)&1)<<7)|0x63
}
fn j(off:i32,d:u32)->u32 {
    let n=off as u32;
    (((n>>20)&1)<<31)|(((n>>1)&1023)<<21)|(((n>>11)&1)<<20)
        |(n&0xff000)|(d<<7)|0x6f
}
fn main()->io::Result<()> {
    let args:Vec<_>=std::env::args().collect();
    let rom=[
        i(32,0,0,1,0x13), i(0,0,0,2,0x13), i(1,0,0,3,0x13),
        r(3,2,2), i(1,3,0,3,0x13), i(-1,1,0,1,0x13), b(-12,0,1),
        i(528,0,0,4,0x13), b(16,4,2), j(16,5),
        i(1,6,0,7,0x13), j(16,0), 0xffff_ffff,
        i(-1,2,0,6,0x1b), i(0,5,0,0,0x67),
        i(31,3,1,8,0x1b), i(7,0,0,0,0x13), i(99,0,0,9,0x13),
    ];
    let mut rom_out=BufWriter::new(File::create(&args[1])?);
    for word in rom { writeln!(rom_out,"{word:08x}")?; }
    rom_out.flush()?;
    let mut out=BufWriter::new(File::create(&args[2])?);
    let mut regs=[0u64;32];
    let mut pc=0usize;
    let mut n=0;
    // Expected outcomes specified by program position, not RTL instruction bits.
    while pc!=18 {
        assert!(n<200);
        let old=pc;
        pc+=1;
        match old {
            0=>regs[1]=32,
            1=>regs[2]=0,
            2=>regs[3]=1,
            3=>regs[2]+=regs[3],
            4=>regs[3]+=1,
            5=>regs[1]-=1,
            6=>if regs[1]!=0 {pc=3;},
            7=>regs[4]=528,
            8=>if regs[2]!=regs[4] {pc=12;},
            9=>{regs[5]=BASE+40; pc=13;},
            10=>regs[7]=regs[6]+1,
            11=>pc=15,
            12=>panic!("wrong-path poison"),
            13=>regs[6]=(regs[2] as u32).wrapping_sub(1) as i32 as i64 as u64,
            14=>pc=((regs[5]-BASE)/4) as usize,
            15=>regs[8]=((regs[3] as u32)<<31) as i32 as i64 as u64,
            16=>{},
            17=>regs[9]=99,
            _=>unreachable!(),
        }
        n+=1;
        write!(out,"{:016x}",BASE+4*pc as u64)?;
        for v in regs { write!(out," {v:016x}")?; }
        writeln!(out)?;
    }
    assert_eq!(n,141);
    assert_eq!((regs[2],regs[7],regs[8],regs[9]),(528,528,0xffff_ffff_8000_0000,99));
    out.flush()
}
