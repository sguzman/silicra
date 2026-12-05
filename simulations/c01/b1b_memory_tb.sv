`timescale 1ns/1ps
module b1b_memory_tb;
  reg clk=0, reset=1, instr_valid=0, mem_ready=0, mem_error=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  reg [63:0] mem_rdata=0;
  wire [63:0] debug_data,pc,mem_addr,mem_wdata;
  wire [1:0] mem_size;
  wire retire,fault,mem_valid,mem_write;
  c01_b1b dut(.*);
  always #50 clk=~clk;
  reg [7:0] mem [0:127];
  integer k, stores=0, transactions=0, checks=0;
  always @(posedge clk) if(mem_valid && mem_ready) begin
    transactions=transactions+1;
    if(mem_write && !mem_error) begin
      if(mem_addr+(64'd1<<mem_size)>128) $fatal(1,"out of test memory");
      for(integer j=0;j<(1<<mem_size);j=j+1)
        mem[mem_addr+j] <= mem_wdata[8*j+:8];
      stores=stores+1;
    end
  end
  function automatic [31:0] load(input [11:0] off,input [4:0] base,input [2:0] fn,input [4:0] dst);
    load={off,base,fn,dst,7'h03};
  endfunction
  function automatic [31:0] store(input [11:0] off,input [4:0] base,src,input [2:0] fn);
    store={off[11:5],src,base,fn,off[4:0],7'h23};
  endfunction
  function automatic [31:0] addi(input [11:0] imm,input [4:0] src,dst);
    addi={imm,src,3'b0,dst,7'h13};
  endfunction
  task automatic restart;
    begin
      @(negedge clk); reset=1; instr_valid=0; mem_ready=0; mem_error=0;
      @(posedge clk); #1;
      if(pc!==64'h80000000 || retire!==0 || fault!==0 || mem_valid!==0) $fatal(1,"reset");
      @(negedge clk); reset=0;
    end
  endtask
  task automatic regcheck(input [4:0] idx,input [63:0] expected);
    begin debug_addr=idx; #1; if(debug_data!==expected) $fatal(1,"register x%0d got=%h expected=%h",idx,debug_data,expected); checks=checks+1; end
  endtask
  task automatic alu(input [31:0] word);
    reg [63:0] prior;
    begin
      prior=pc; @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1; instr_valid=0;
      if(retire!==1 || fault!==0 || mem_valid!==0 || pc!==prior+4) $fatal(1,"ALU");
      checks=checks+1;
    end
  endtask
  task automatic issue(input [31:0] word,input wr,input [63:0] addr,input [1:0] size,input [63:0] data,input integer waits,input err);
    reg [63:0] prior, held_data;
    integer before_stores,before_tx;
    begin
      prior=pc; before_stores=stores; before_tx=transactions;
      @(negedge clk); instr=word; instr_valid=1; mem_ready=0; mem_error=0;
      @(posedge clk); #1;
      if(retire!==0 || fault!==0 || pc!==prior || mem_valid!==1) $fatal(1,"issue");
      held_data=mem_wdata;
      if(mem_write!==wr || mem_addr!==addr || mem_size!==size || (wr && held_data!==data)) $fatal(1,"request metadata");
      repeat(waits) begin
        @(posedge clk); #1;
        if(mem_valid!==1 || mem_write!==wr || mem_addr!==addr || mem_size!==size || mem_wdata!==held_data || retire!==0 || fault!==0 || pc!==prior || stores!=before_stores || transactions!=before_tx) $fatal(1,"unstable pending request");
      end
      @(negedge clk); mem_rdata=0;
      if(!wr && !err) begin
        for(integer j=0;j<(1<<size);j=j+1) mem_rdata[8*j+:8]=mem[addr+j];
      end
      mem_error=err; mem_ready=1;
      @(posedge clk); #1; instr_valid=0; mem_ready=0; mem_error=0;
      if(mem_valid!==0 || retire!==!err || fault!==err || pc!==(err ? prior : prior+4)) $fatal(1,"completion");
      if(transactions!=before_tx+1 || stores!=before_stores+((wr&&!err)?1:0)) $fatal(1,"side effects");
      @(posedge clk); #1;
      if(retire!==0 || mem_valid!==0 || stores!=before_stores+((wr&&!err)?1:0)) $fatal(1,"duplicate completion");
      checks=checks+1;
    end
  endtask
  task automatic reject(input [31:0] word);
    reg [63:0] prior;
    integer tx;
    begin
      prior=pc; tx=transactions;
      @(negedge clk); instr=word; instr_valid=1; mem_ready=1;
      @(posedge clk); #1; instr_valid=0; mem_ready=0;
      if(fault!==1 || retire!==0 || mem_valid!==0 || pc!==prior || transactions!=tx) $fatal(1,"illegal/misaligned request");
      checks=checks+1;
    end
  endtask
  integer old_stores,old_tx;
  initial begin
    for(k=0;k<128;k=k+1) mem[k]=8'h55;
    mem[0]=8'h80; mem[1]=8'h81; mem[2]=8'h82; mem[3]=8'h83;
    mem[4]=8'h84; mem[5]=8'h85; mem[6]=8'h86; mem[7]=8'h87;
    restart();
    alu(addi(12'd8,0,1));
    issue(load(12'hff8,1,0,2),0,0,0,0,3,0); regcheck(2,64'hffffffffffffff80);
    issue(load(12'hff8,1,4,2),0,0,0,0,0,0); regcheck(2,64'h80);
    issue(load(12'hff8,1,1,2),0,0,1,0,1,0); regcheck(2,64'hffffffffffff8180);
    issue(load(12'hff8,1,5,2),0,0,1,0,2,0); regcheck(2,64'h8180);
    issue(load(12'hff8,1,2,2),0,0,2,0,0,0); regcheck(2,64'hffffffff83828180);
    issue(load(12'hff8,1,6,2),0,0,2,0,1,0); regcheck(2,64'h83828180);
    issue(load(12'hff8,1,3,2),0,0,3,0,3,0); regcheck(2,64'h8786858483828180);
    issue(store(0,1,2,3),1,8,3,64'h8786858483828180,4,0);
    issue(store(12'd8,1,2,2),1,16,2,64'h8786858483828180,0,0);
    issue(store(12'd12,1,2,1),1,20,1,64'h8786858483828180,1,0);
    issue(store(12'd14,1,2,0),1,22,0,64'h8786858483828180,2,0);
    if({mem[23],mem[22],mem[21],mem[20],mem[19],mem[18],mem[17],mem[16]}!==64'h5580818083828180) $fatal(1,"byte lanes");
    issue(load(0,1,3,0),0,8,3,0,1,0); regcheck(0,0);
    issue(load(0,1,3,1),0,8,3,0,1,0); regcheck(1,64'h8786858483828180);
    restart(); alu(addi(12'd8,0,1)); alu(addi(12'd9,0,2));
    issue(load(0,1,3,2),0,8,3,0,2,1); regcheck(2,9);
    restart(); issue(load(0,0,0,0),0,0,0,0,0,1); regcheck(0,0);
    restart(); alu(addi(12'd3,0,2));
    issue(store(0,0,2,3),1,0,3,3,1,1);
    if(mem[0]!==8'h80) $fatal(1,"failed store mutated memory");
    restart(); reject(load(1,0,1,2)); regcheck(2,0);
    restart(); reject(store(2,0,0,2));
    restart(); reject(load(0,0,7,2));
    restart(); reject(store(0,0,0,4));
    restart(); alu(addi(12'hfff,0,1));
    issue(load(1,1,0,2),0,0,0,0,0,0); regcheck(2,64'hffffffffffffff80);
    // Reset cancels a pending request even if responder is ready on reset edge.
    restart(); old_stores=stores; old_tx=transactions;
    @(negedge clk); instr=store(0,0,0,3); instr_valid=1;
    @(posedge clk); #1; if(mem_valid!==1) $fatal(1,"pending reset setup");
    @(negedge clk); reset=1; mem_ready=1; #1;
    if(mem_valid!==0) $fatal(1,"request not suppressed during reset");
    @(posedge clk); #1; instr_valid=0; mem_ready=0;
    if(stores!=old_stores || transactions!=old_tx || mem_valid!==0 || retire!==0 || fault!==0 || pc!==64'h80000000) $fatal(1,"reset cancellation");
    $display("PASS: C01-B1b memory directed checks=%0d transactions=%0d stores=%0d",checks,transactions,stores);
    $finish;
  end
endmodule
