// B3a: tagged registered fetch stage + unchanged B2b execution engine.
// Combinational instruction memory interface; no outstanding fetch responses.
module c01_b3a(
  input wire clk, reset,
  input wire irq_software, irq_timer, irq_external,
  output wire [63:0] fetch_addr,
  input wire fetch_valid,
  input wire [31:0] fetch_word,
  input wire [4:0] debug_addr,
  output wire [63:0] debug_data, pc,
  output wire retire, fault,
  output wire mem_valid, mem_write,
  output wire [63:0] mem_addr, mem_wdata,
  output wire [1:0] mem_size,
  input wire mem_ready, mem_error,
  input wire [63:0] mem_rdata
);
  reg slot_valid;
  reg [63:0] slot_pc;
  reg [31:0] slot_word;
  wire match_pc = slot_valid && slot_pc==pc;
  wire instr_valid = match_pc && !mem_valid && !reset;
  // Static sequential prediction, including while an issued memory op waits.
  assign fetch_addr = (match_pc || mem_valid) ? pc+64'd4 : pc;
  always @(posedge clk) begin
    if(reset) begin
      slot_valid<=0; slot_pc<=0; slot_word<=0;
    end else if(fetch_valid) begin
      slot_valid<=1; slot_pc<=fetch_addr; slot_word<=fetch_word;
    end else if(instr_valid) begin
      // Current slot offered to execution; never replay it without refetch.
      slot_valid<=0;
    end else if(slot_valid && slot_pc!=fetch_addr) begin
      slot_valid<=0;
    end
  end
  c01_b2b core(
    .clk(clk), .reset(reset), .instr_valid(instr_valid), .instr(slot_word),
    .irq_software(irq_software), .irq_timer(irq_timer), .irq_external(irq_external),
    .debug_addr(debug_addr), .debug_data(debug_data), .pc(pc),
    .retire(retire), .fault(fault),
    .mem_valid(mem_valid), .mem_write(mem_write), .mem_addr(mem_addr),
    .mem_wdata(mem_wdata), .mem_size(mem_size), .mem_ready(mem_ready),
    .mem_error(mem_error), .mem_rdata(mem_rdata)
  );
endmodule
