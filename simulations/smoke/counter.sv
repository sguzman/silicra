// Toolchain fixture only; not a product design.
module counter(input logic clk, reset, output logic [1:0] count);
  always_ff @(posedge clk) begin
    if (reset) count <= 2'b00;
    else count <= count + 2'b01;
  end
endmodule

module counter_tb;
  logic clk = 0, reset = 1;
  logic [1:0] count;
  counter dut(.clk(clk), .reset(reset), .count(count));
  always #5 clk = ~clk;
  initial begin
    @(negedge clk);
    if (count !== 2'b00) $fatal(1, "reset");
    reset = 0;
    for (integer i = 1; i <= 8; i++) begin
      @(negedge clk);
      if (count !== (i % 4)) $fatal(1, "count mismatch at %0d", i);
    end
    reset = 1;
    @(negedge clk);
    if (count !== 2'b00) $fatal(1, "final reset");
    $display("PASS: counter wrap and reset");
    $finish;
  end
endmodule
