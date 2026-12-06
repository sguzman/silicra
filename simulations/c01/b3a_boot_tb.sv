`timescale 1ns/1ps
module b3a_boot_tb;
  reg clk=0, reset=1, irq_software=0, irq_timer=1, irq_external=0;
  wire fetch_valid,mem_valid,mem_write,retire,fault;
  wire [63:0] pc,debug_data,mem_addr,mem_wdata;
  wire [1:0] mem_size;
  reg [4:0] debug_addr=0;
  reg [31:0] rom[0:67];
  wire [31:0] fetch_word;
  wire [63:0] fetch_addr;
  reg [7:0] ram[0:255];
  reg [63:0] mem_rdata;
  wire mem_error=0;
  wire mem_ready=mem_valid;
  c01_b3a dut(.*);
  always #50 clk=~clk;
  assign fetch_valid=(fetch_addr>=64'h80000000 && fetch_addr<64'h80000110 && fetch_addr[1:0]==0);
  assign fetch_word=fetch_valid ? rom[(fetch_addr-64'h80000000)>>2] : 32'hffffffff;
  integer i,j,cycles=0,retired=0,traps=0,stores=0;
  reg done=0;
  always @* begin
    mem_rdata=0;
    if(mem_valid && !mem_write && mem_addr+(64'd1<<mem_size)<=256)
      for(integer k=0;k<8;k=k+1) if(k<(1<<mem_size)) mem_rdata[8*k+:8]=ram[mem_addr+k];
  end
  always @(posedge clk) begin
    if(mem_valid && mem_ready) begin
      if(mem_addr+(64'd1<<mem_size)>256) $fatal(1,"RAM bounds");
      if(mem_write) begin
        for(integer k=0;k<(1<<mem_size);k=k+1) ram[mem_addr+k]<=mem_wdata[8*k+:8];
        stores=stores+1;
        if(mem_addr==136) begin
          if(mem_wdata!==64'd99 || mem_size!==2'd3) $fatal(1,"signature");
          done<=1;
        end
      end
    end
  end
  task automatic regcheck(input [4:0] d,input [63:0] expected);
    begin debug_addr=d; #1; if(debug_data!==expected) $fatal(1,"x%0d=%h expected=%h",d,debug_data,expected); end
  endtask
  string path;
  initial begin
    if(!$value$plusargs("rom=%s",path)) $fatal(1,"missing ROM");
    $readmemh(path,rom);
    for(i=0;i<256;i=i+1) ram[i]=0;
    @(posedge clk); #1; @(negedge clk); reset=0;
    while(!done && cycles<150) begin
      @(posedge clk); #1; cycles=cycles+1;
      if(retire) retired=retired+1;
      if(fault) begin
        traps=traps+1;
        if(retire || pc!==64'h80000100 || traps!=1) $fatal(1,"unexpected trap");
        irq_timer=0;
      end
    end
    if(!done || traps!=1 || stores!=2 || retired!=30 || pc!==64'h80000038) $fatal(1,"boot cycles=%0d retired=%0d traps=%0d stores=%0d pc=%h",cycles,retired,traps,stores,pc);
    regcheck(3,15); regcheck(4,15); regcheck(6,42); regcheck(7,99);
    regcheck(10,64'h8000000000000007); regcheck(11,64'h8000002c); regcheck(12,1);
    if({ram[135],ram[134],ram[133],ram[132],ram[131],ram[130],ram[129],ram[128]}!==64'd15) $fatal(1,"sum");
    $display("PASS: C01-B3a fetched boot retired=%0d traps=%0d stores=%0d cycles=%0d",retired,traps,stores,cycles); $finish;
  end
endmodule
