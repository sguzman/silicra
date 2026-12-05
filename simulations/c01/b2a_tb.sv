`timescale 1ns/1ps
module b2a_tb;
  reg clk=0,reset=1,instr_valid=0,mem_ready=0,mem_error=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  reg [63:0] mem_rdata=0;
  wire [63:0] debug_data,pc,mem_addr,mem_wdata;
  wire [1:0] mem_size;
  wire retire,fault,mem_valid,mem_write;
  c01_b2a dut(.*);
  always #50 clk=~clk;
  integer checks=0;
  function automatic [31:0] csr(input [11:0] addr,input [4:0] src,input [2:0] fn,input [4:0] dst);
    csr={addr,src,fn,dst,7'h73};
  endfunction
  function automatic [31:0] addi(input [11:0] imm,input [4:0] src,dst);
    addi={imm,src,3'b0,dst,7'h13};
  endfunction
  task automatic regcheck(input [4:0] idx,input [63:0] value);
    begin debug_addr=idx; #1; if(debug_data!==value) $fatal(1,"x%0d got=%h expected=%h",idx,debug_data,value); checks=checks+1; end
  endtask
  task automatic step(input [31:0] word,input [63:0] target);
    begin
      @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1; instr_valid=0;
      if(retire!==1 || fault!==0 || mem_valid!==0 || pc!==target) $fatal(1,"retire %h pc=%h expected=%h",word,pc,target);
      checks=checks+1;
    end
  endtask
  task automatic seq(input [31:0] word);
    begin step(word,pc+4); end
  endtask
  task automatic readcsr(input [11:0] addr,input [63:0] value);
    begin seq(csr(addr,0,2,20)); regcheck(20,value); end
  endtask
  localparam [63:0] HANDLER=64'h80000100;
  reg [63:0] saved;
  task automatic check_trap(input [63:0] origin,why,tval);
    begin
      if(fault!==1 || retire!==0 || pc!==HANDLER || mem_valid!==0) $fatal(1,"trap redirect");
      checks=checks+1;
      readcsr(12'h341,origin); readcsr(12'h342,why); readcsr(12'h343,tval);
    end
  endtask
  task automatic trap(input [31:0] word,input [63:0] why,tval);
    reg [63:0] origin;
    begin
      origin=pc; @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1; instr_valid=0;
      check_trap(origin,why,tval);
    end
  endtask
  task automatic recover;
    begin
      seq(csr(12'h341,0,2,21)); seq(addi(4,21,21)); seq(csr(12'h341,21,1,0));
      debug_addr=21; #1; step(32'h30200073,debug_data);
    end
  endtask
  task automatic memory_fault(input [31:0] word,input [63:0] why);
    reg [63:0] origin;
    begin
      origin=pc;
      @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1;
      if(mem_valid!==1 || retire!==0 || fault!==0 || pc!==origin) $fatal(1,"request");
      @(posedge clk); #1;
      if(mem_valid!==1 || pc!==origin || retire!==0) $fatal(1,"wait");
      @(negedge clk); mem_ready=1; mem_error=1;
      @(posedge clk); #1; instr_valid=0; mem_ready=0; mem_error=0;
      check_trap(origin,why,64'd0);
      recover();
    end
  endtask
  initial begin
    @(posedge clk); #1; @(negedge clk); reset=0;
    readcsr(12'h305,HANDLER); readcsr(12'h300,64'h1800); readcsr(12'hf14,0);
    // All six CSR instruction forms; zero masks must not write.
    seq(addi(12'h55,0,1)); seq(csr(12'h340,1,1,2)); regcheck(2,0);
    seq(csr(12'h340,3,6,2)); regcheck(2,64'h55); readcsr(12'h340,64'h57);
    seq(csr(12'h340,1,3,2)); regcheck(2,64'h57); readcsr(12'h340,2);
    seq(csr(12'h340,9,5,2)); regcheck(2,2);
    seq(csr(12'h340,1,2,2)); regcheck(2,9); readcsr(12'h340,64'h5d);
    seq(csr(12'h340,1,7,2)); regcheck(2,64'h5d); readcsr(12'h340,64'h5c);
    seq(csr(12'hf14,0,6,2)); regcheck(2,0);
    // A nonzero rs1 index holding zero still attempts a write.
    trap(csr(12'hf14,31,2,2),2,{32'b0,csr(12'hf14,31,2,2)}); regcheck(2,0); recover();
    seq(csr(12'h300,8,5,0)); readcsr(12'h300,64'h1808);
    saved=pc; trap(32'h00000073,11,0); readcsr(12'h300,64'h1880);
    recover(); if(pc!==saved+4) $fatal(1,"ecall return");
    readcsr(12'h300,64'h1888);
    saved=pc; trap(32'h00100073,3,saved); recover();
    trap(32'hffffffff,2,64'hffffffff); recover();
    trap(32'h002000ef,0,pc+2); regcheck(1,64'h55); recover();
    trap(32'h00101103,4,1); recover();
    trap(32'h00002123,6,2); recover();
    memory_fault(32'h00003103,5); // LD x2,0(x0)
    memory_fault(32'h00003023,7); // SD x0,0(x0)
    seq(32'h0ff0000f); // FENCE, ordered bus
    // Direct-only mtvec and IALIGN=32 mepc masks.
    seq(csr(12'h305,1,6,0)); readcsr(12'h305,HANDLER);
    seq(csr(12'h341,3,5,0)); readcsr(12'h341,0);
    // Unknown CSR traps rather than silently returning zero.
    trap(csr(12'h777,0,2,2),2,{32'b0,csr(12'h777,0,2,2)}); recover();
    $display("PASS: C01-B2a machine trap and CSR checks=%0d",checks); $finish;
  end
endmodule
