`timescale 1ns/1ps
module b2b_irq_tb;
  reg clk=0, reset=1, instr_valid=0, irq_software=0, irq_timer=0, irq_external=0, mem_ready=0,mem_error=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  reg [63:0] mem_rdata=0;
  wire [63:0] debug_data,pc,mem_addr,mem_wdata;
  wire [1:0] mem_size;
  wire retire,fault,mem_valid,mem_write;
  c01_b2b dut(.*);
  always #50 clk=~clk;
  integer checks=0;
  function automatic [31:0] csr(input [11:0] addr,input [4:0] src,input [2:0] fn,input [4:0] dst);
    csr={addr,src,fn,dst,7'h73};
  endfunction
  task automatic step(input [31:0] word,input [63:0] target);
    begin
      @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1; instr_valid=0;
      if(retire!==1 || fault!==0 || pc!==target || mem_valid!==0) $fatal(1,"step word=%h pc=%h expected=%h",word,pc,target);
      checks=checks+1;
    end
  endtask
  task automatic seq(input [31:0] word); begin step(word,pc+4); end endtask
  task automatic readcsr(input [11:0] addr,input [63:0] expected);
    begin seq(csr(addr,0,2,20)); debug_addr=20; #1; if(debug_data!==expected) $fatal(1,"csr %h got=%h expected=%h",addr,debug_data,expected); checks=checks+1; end
  endtask
  task automatic restart;
    begin
      @(negedge clk); reset=1; instr_valid=0; irq_software=0; irq_timer=0; irq_external=0; mem_ready=0;
      @(posedge clk); #1; @(negedge clk); reset=0;
    end
  endtask
  task automatic setup;
    begin
      // x1 = 0x1000-0x778 = 0x888, all three machine IRQ enables.
      seq(32'h000010b7); seq(32'h88808093);
      seq(csr(12'h304,1,1,0)); readcsr(12'h304,64'h888);
      seq(csr(12'h300,8,6,0));
    end
  endtask
  task automatic check_irq(input [63:0] origin,input [63:0] code);
    begin
      if(fault!==1 || retire!==0 || pc!==64'h80000100 || mem_valid!==0) $fatal(1,"IRQ boundary");
      readcsr(12'h341,origin); readcsr(12'h342,64'h8000000000000000|code);
      readcsr(12'h343,0); readcsr(12'h300,64'h1880);
      checks=checks+1;
    end
  endtask
  reg [63:0] origin;
  initial begin
    restart();
    irq_timer=1; readcsr(12'h344,64'h80);
    seq(csr(12'h344,0,1,0)); readcsr(12'h344,64'h80); // writes ignored
    irq_timer=0; setup();
    origin=pc;
    @(negedge clk); irq_software=1; irq_timer=1; irq_external=1; instr_valid=1; instr=32'h00100313;
    @(posedge clk); #1; instr_valid=0;
    check_irq(origin,11);
    debug_addr=6; #1; if(debug_data!==0) $fatal(1,"interrupted instruction retired");
    irq_external=0;
    step(32'h30200073,origin); // software remains highest pending
    @(posedge clk); #1; check_irq(origin,3);
    irq_software=0; step(32'h30200073,origin);
    @(posedge clk); #1; check_irq(origin,7);
    irq_timer=0; step(32'h30200073,origin); seq(32'h00100313);
    debug_addr=6; #1; if(debug_data!==1) $fatal(1,"resume");
    // IRQ waits for an outstanding load; mepc is the next instruction.
    restart(); setup(); origin=pc;
    @(negedge clk); instr=32'h00003383; instr_valid=1; // LD x7,0(x0)
    @(posedge clk); #1; if(mem_valid!==1 || retire!==0) $fatal(1,"load issue");
    @(negedge clk); irq_timer=1;
    repeat(3) begin @(posedge clk); #1; if(mem_valid!==1 || fault!==0 || retire!==0 || pc!==origin) $fatal(1,"IRQ interrupted pending bus"); end
    @(negedge clk); mem_rdata=64'h123456789abcdef0; mem_ready=1;
    @(posedge clk); #1; mem_ready=0; instr_valid=0;
    if(retire!==1 || fault!==0 || pc!==origin+4) $fatal(1,"load retirement");
    debug_addr=7; #1; if(debug_data!==64'h123456789abcdef0) $fatal(1,"load data");
    @(posedge clk); #1; check_irq(origin+4,7);
    irq_timer=0; step(32'h30200073,origin+4);
    $display("PASS: C01-B2b interrupt checks=%0d",checks); $finish;
  end
endmodule
