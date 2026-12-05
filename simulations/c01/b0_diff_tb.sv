`timescale 1ns/1ps
module b0_diff_tb;
  reg clk=0, reset=1, instr_valid=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  wire [63:0] debug_data,pc;
  wire retire,fault;
  c01_b0 dut(.*);
  always #50 clk=~clk;
  integer fd, rc, idx, n=0;
  reg [31:0] word;
  reg [63:0] expected_pc, expected_reg;
  string path;
  initial begin
    if (!$value$plusargs("vectors=%s",path)) $fatal(1,"missing vectors");
    fd=$fopen(path,"r");
    if(fd==0) $fatal(1,"cannot open vectors");
    @(posedge clk); #1;
    if(pc!==64'h80000000 || retire!==0 || fault!==0) $fatal(1,"reset");
    @(negedge clk); reset=0;
    while(!$feof(fd)) begin
      rc=$fscanf(fd,"%h",word);
      if(rc==1) begin
        if($fscanf(fd,"%h",expected_pc)!=1) $fatal(1,"missing PC");
        @(negedge clk); instr=word; instr_valid=1;
        @(posedge clk); #1; instr_valid=0;
        if(retire!==1 || fault!==0 || pc!==expected_pc)
          $fatal(1,"step=%0d insn=%h PC=%h expected=%h retire=%b fault=%b",n,word,pc,expected_pc,retire,fault);
        for(idx=0;idx<32;idx=idx+1) begin
          if($fscanf(fd,"%h",expected_reg)!=1) $fatal(1,"truncated registers at %0d",n);
          debug_addr=idx[4:0]; #1;
          if(debug_data!==expected_reg)
            $fatal(1,"step=%0d insn=%h x%0d=%h expected=%h",n,word,idx,debug_data,expected_reg);
        end
        n=n+1;
      end else if(!$feof(fd)) $fatal(1,"malformed vector file");
    end
    $fclose(fd);
    if(n!=4096) $fatal(1,"expected 4096 vectors, got %0d",n);
    $display("PASS: C01-B0 differential steps=%0d registers=%0d",n,n*32);
    $finish;
  end
endmodule
