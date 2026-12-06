`timescale 1ns/1ps
module b3a_frontend_tb;
  reg clk=0,reset=1,irq_software=0,irq_timer=0,irq_external=0;
  reg [4:0] debug_addr=0;
  wire [63:0] debug_data,pc,fetch_addr,mem_addr,mem_wdata;
  wire retire,fault,mem_valid,mem_write;
  wire [1:0] mem_size;
  reg mem_ready=0,mem_error=0;
  reg [63:0] mem_rdata=0;
  reg fetch_available=1;
  wire fetch_valid=fetch_available;
  reg [31:0] fetch_word;
  localparam [63:0] BASE=64'h80000000;
  c01_b3a dut(.*);
  always #50 clk=~clk;
  // 0..3 sequential dependent arithmetic; 4 skips poison at 5.
  // 6 issues a load; 7 consumes its result; 8 is a self-loop.
  always @* begin
    case(fetch_addr)
      BASE:   fetch_word=32'h00100093; // addi x1,x0,1
      BASE+4: fetch_word=32'h00108093; // addi x1,x1,1
      BASE+8: fetch_word=32'h00108093;
      BASE+12:fetch_word=32'h00108093;
      BASE+16:fetch_word=32'h0080006f; // jal x0,+8
      BASE+20:fetch_word=32'h06300093; // poison x1=99
      BASE+24:fetch_word=32'h00003103; // ld x2,0(x0)
      BASE+28:fetch_word=32'h00110193; // addi x3,x2,1
      BASE+32:fetch_word=32'h0000006f;
      default:fetch_word=32'hffffffff;
    endcase
  end
  integer cycles=0,retired=0,checks=0;
  task automatic tick;
    begin
      @(posedge clk); #1; cycles=cycles+1;
      if(fault!==0) $fatal(1,"unexpected fault");
      if(retire) retired=retired+1;
    end
  endtask
  task automatic expect_pc(input [63:0] addr,input r);
    begin
      if(pc!==addr || retire!==r) $fatal(1,"cycle=%0d pc=%h expected=%h retire=%b expected=%b",cycles,pc,addr,retire,r);
      checks=checks+1;
    end
  endtask
  task automatic regcheck(input [4:0] d,input [63:0] v);
    begin debug_addr=d; #1; if(debug_data!==v) $fatal(1,"x%0d=%h expected=%h",d,debug_data,v); checks=checks+1; end
  endtask
  initial begin
    @(posedge clk); #1;
    @(negedge clk); reset=0; fetch_available=0;
    repeat(3) begin tick(); expect_pc(BASE,0); end
    @(negedge clk); fetch_available=1;
    tick(); expect_pc(BASE,0); // registered fill
    for(integer i=1;i<=4;i=i+1) begin tick(); expect_pc(BASE+4*i,1); end
    regcheck(1,4);
    tick(); expect_pc(BASE+24,1); // branch prediction was sequential
    tick(); expect_pc(BASE+24,0); // wrong-path slot discarded
    tick(); expect_pc(BASE+24,0); // load issue, sequential prefetch
    if(mem_valid!==1 || mem_addr!==0 || mem_size!==3 || mem_write!==0) $fatal(1,"load issue");
    @(negedge clk); fetch_available=0;
    repeat(3) begin tick(); expect_pc(BASE+24,0); if(mem_valid!==1) $fatal(1,"memory stall"); end
    @(negedge clk); mem_rdata=41; mem_ready=1;
    tick(); expect_pc(BASE+28,1);
    @(negedge clk); mem_ready=0;
    tick(); expect_pc(BASE+32,1); // buffered instruction survives unavailable fetch
    regcheck(1,4); regcheck(2,41); regcheck(3,42);
    tick(); expect_pc(BASE+32,0);
    @(negedge clk); fetch_available=1;
    tick(); expect_pc(BASE+32,0); tick(); expect_pc(BASE+32,1);
    if(retired!=8) $fatal(1,"retirement count %0d",retired);
    // Reset discards a fetched instruction even when ROM is available.
    @(negedge clk); reset=1;
    @(posedge clk); #1;
    if(pc!==BASE || retire!==0 || mem_valid!==0) $fatal(1,"reset");
    @(negedge clk); reset=0; fetch_available=0;
    tick(); expect_pc(BASE,0); regcheck(1,0);
    $display("PASS: C01-B3a frontend checks=%0d retirements=%0d",checks,retired);
    $finish;
  end
endmodule
