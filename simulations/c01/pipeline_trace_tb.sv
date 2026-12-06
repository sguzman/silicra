`timescale 1ns/1ps
module pipeline_trace_tb;
  reg clk=0,reset=1;
  wire irq_software=0,irq_timer=0,irq_external=0;
  wire mem_ready=0,mem_error=0;
  wire [63:0] mem_rdata=0;
  wire [63:0] pc,debug_data,mem_addr,mem_wdata,fetch_addr;
  wire [1:0] mem_size;
  wire retire,fault,mem_valid,mem_write;
  reg [4:0] debug_addr=0;
  reg [31:0] rom[0:17];
  integer cycles=0, retired=0, stalls=0;
  wire available = (stalls==0 || (cycles%7!=2 && cycles%7!=3));
  localparam [63:0] BASE=64'h80000000;
  wire fetch_valid=available && fetch_addr>=BASE && fetch_addr<BASE+72 && fetch_addr[1:0]==0;
  wire [31:0] fetch_word=fetch_valid ? rom[(fetch_addr-BASE)>>2] : 32'hffffffff;
`ifdef B3A
  c01_b3a dut(.*);
`elsif B3B
  c01_b3b dut(.*);
`else
  wire instr_valid=fetch_valid;
  wire [31:0] instr=fetch_word;
  assign fetch_addr=pc;
  c01_b2b dut(.*);
`endif
  always #50 clk=~clk;
  integer fd,idx;
  reg [63:0] expected_pc,expected_reg;
  string rom_path,trace_path;
  initial begin
    if(!$value$plusargs("rom=%s",rom_path) || !$value$plusargs("trace=%s",trace_path)) $fatal(1,"missing input");
    if($value$plusargs("stalls=%d",stalls)) begin end
    $readmemh(rom_path,rom);
    fd=$fopen(trace_path,"r"); if(fd==0) $fatal(1,"trace open");
    @(posedge clk); #1; @(negedge clk); reset=0;
    while(retired<141 && cycles<2000) begin
      @(posedge clk); #1; cycles=cycles+1;
      if(fault!==0 || mem_valid!==0) $fatal(1,"unexpected exception/memory at cycle %0d",cycles);
      if(retire) begin
        if($fscanf(fd,"%h",expected_pc)!=1 || pc!==expected_pc) $fatal(1,"retirement %0d PC got=%h expected=%h",retired,pc,expected_pc);
        for(idx=0;idx<32;idx=idx+1) begin
          if($fscanf(fd,"%h",expected_reg)!=1) $fatal(1,"truncated trace");
          debug_addr=idx[4:0]; #1;
          if(debug_data!==expected_reg) $fatal(1,"retirement %0d x%0d got=%h expected=%h",retired,idx,debug_data,expected_reg);
        end
        retired=retired+1;
      end
    end
    if(retired!=141) $fatal(1,"timeout retired=%0d cycles=%0d",retired,cycles);
    if($fscanf(fd,"%h",expected_pc)==1) $fatal(1,"extra expected retirement");
    $fclose(fd);
    $display("PASS: C01 pipeline trace retired=%0d registers=%0d cycles=%0d stalls=%0d",retired,retired*32,cycles,stalls);
    $finish;
  end
endmodule
