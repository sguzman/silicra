`timescale 1ns/1ps
module b1b_diff_tb;
  reg clk=0,reset=1,instr_valid=0,mem_ready=0,mem_error=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  reg [63:0] mem_rdata=0;
  wire [63:0] debug_data,pc,mem_addr,mem_wdata;
  wire [1:0] mem_size;
  wire retire,fault,mem_valid,mem_write;
  c01_b1b dut(.*);
  always #100 clk=~clk;
  reg [7:0] mem[0:127];
  integer tx=0;
  always @(posedge clk) if(mem_valid && mem_ready) begin
    if(mem_addr+(64'd1<<mem_size)>128) $fatal(1,"bus bounds");
    tx=tx+1;
    if(mem_write) for(integer k=0;k<(1<<mem_size);k=k+1) mem[mem_addr+k]<=mem_wdata[8*k+:8];
  end
  integer fd,rc,n=0,i,request,wr,size,delay,prior_tx;
  reg [31:0] word;
  reg [63:0] expected_pc,addr,data,expected_reg,prior_pc,held;
  reg [7:0] expected_byte;
  string path;
  initial begin
    for(i=0;i<128;i=i+1) mem[i]=(i*73+129)&255;
    if(!$value$plusargs("vectors=%s",path)) $fatal(1,"vectors missing");
    fd=$fopen(path,"r"); if(fd==0) $fatal(1,"open");
    @(posedge clk); #1; @(negedge clk); reset=0;
    while(!$feof(fd)) begin
      rc=$fscanf(fd,"%h",word);
      if(rc==1) begin
        if($fscanf(fd,"%h %h %h %h %h %h %h",expected_pc,request,wr,addr,size,data,delay)!=7) $fatal(1,"header");
        prior_pc=pc; prior_tx=tx;
        @(negedge clk); instr=word; instr_valid=1;
        @(posedge clk); #1;
        if(request!=0) begin
          held=mem_wdata;
          if(mem_valid!==1 || mem_write!==wr[0] || mem_addr!==addr || mem_size!==size[1:0] || (wr!=0 && mem_wdata!==data) || retire!==0 || fault!==0 || pc!==prior_pc) $fatal(1,"request step %0d",n);
          repeat(delay) begin
            @(posedge clk); #1;
            if(mem_valid!==1 || mem_write!==wr[0] || mem_addr!==addr || mem_size!==size[1:0] || mem_wdata!==held || retire!==0 || fault!==0 || pc!==prior_pc || tx!=prior_tx) $fatal(1,"stall step %0d",n);
          end
          @(negedge clk); mem_rdata=0;
          if(wr==0) for(i=0;i<(1<<size);i=i+1) mem_rdata[8*i+:8]=mem[addr+i];
          mem_ready=1;
          @(posedge clk); #1; mem_ready=0;
        end
        instr_valid=0;
        if(retire!==1 || fault!==0 || pc!==expected_pc || mem_valid!==0 || tx!=prior_tx+request) $fatal(1,"retirement step %0d",n);
        for(i=0;i<32;i=i+1) begin
          if($fscanf(fd,"%h",expected_reg)!=1) $fatal(1,"register vector");
          debug_addr=i[4:0]; #1;
          if(debug_data!==expected_reg) $fatal(1,"step %0d x%0d got=%h expected=%h",n,i,debug_data,expected_reg);
        end
        for(i=0;i<128;i=i+1) begin
          if($fscanf(fd,"%h",expected_byte)!=1) $fatal(1,"memory vector");
          if(mem[i]!==expected_byte) $fatal(1,"step %0d byte %0d got=%h expected=%h",n,i,mem[i],expected_byte);
        end
        n=n+1;
      end else if(!$feof(fd)) $fatal(1,"malformed");
    end
    $fclose(fd);
    if(n!=1025 || tx!=1024) $fatal(1,"vector count");
    $display("PASS: C01-B1b differential retirements=%0d transactions=%0d registers=%0d bytes=%0d",n,tx,n*32,n*128);
    $finish;
  end
endmodule
