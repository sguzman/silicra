`timescale 1ns/1ps
module b1a_tb;
  reg clk=0, reset=1, instr_valid=0;
  reg [31:0] instr=0;
  reg [4:0] debug_addr=0;
  wire [63:0] debug_data,pc;
  wire retire,fault;
  integer checks=0;
  c01_b1a dut(.*);
  always #5 clk=~clk;
  function automatic [31:0] enc_i(input [11:0] imm,input [4:0] s,input [2:0] fn,input [4:0] d,input [6:0] op);
    enc_i={imm,s,fn,d,op};
  endfunction
  function automatic [31:0] enc_r(input [6:0] top,input [4:0] b,a,input [2:0] fn,input [4:0] d);
    enc_r={top,b,a,fn,d,7'h33};
  endfunction
  function automatic [31:0] enc_b(input [12:0] imm,input [4:0] b,a,input [2:0] fn);
    enc_b={imm[12],imm[10:5],b,a,fn,imm[4:1],imm[11],7'h63};
  endfunction
  function automatic [31:0] enc_j(input [20:0] imm,input [4:0] d);
    enc_j={imm[20],imm[10:1],imm[11],imm[19:12],d,7'h6f};
  endfunction
  task automatic check_reg(input [4:0] d,input [63:0] expected);
    begin
      debug_addr=d; #1;
      if(debug_data!==expected) $fatal(1,"x%0d got %h expected %h",d,debug_data,expected);
      checks=checks+1;
    end
  endtask
  task automatic step(input [31:0] word,input [63:0] expected_pc);
    begin
      @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1;
      if(!retire || fault || pc!==expected_pc) $fatal(1,"step %h pc=%h expected=%h retire=%b fault=%b",word,pc,expected_pc,retire,fault);
      checks=checks+1;
    end
  endtask
  task automatic seq_step(input [31:0] word);
    reg [63:0] expected_pc;
    begin expected_pc=pc+4; step(word,expected_pc); end
  endtask
  task automatic expect_fault(input [31:0] word);
    reg [63:0] before_pc;
    begin
      before_pc=pc;
      @(negedge clk); instr=word; instr_valid=1;
      @(posedge clk); #1;
      if(retire || !fault || pc!==before_pc) $fatal(1,"fault not precise: %h",word);
      checks=checks+1;
      @(negedge clk); instr=enc_i(12'd1,0,0,1,7'h13);
      @(posedge clk); #1;
      if(retire || !fault || pc!==before_pc) $fatal(1,"fault did not latch");
      checks=checks+1;
    end
  endtask
  task automatic restart;
    begin
      @(negedge clk); reset=1; instr_valid=0;
      @(posedge clk); #1;
      if(pc!==64'h80000000 || retire || fault) $fatal(1,"reset");
      check_reg(1,0); check_reg(0,0);
      @(negedge clk); reset=0;
    end
  endtask
  reg [63:0] saved;
  initial begin
    restart();
    @(posedge clk); #1;
    if(retire || fault || pc!==64'h80000000) $fatal(1,"stall");
    seq_step(enc_i(12'hfff,0,0,1,7'h13)); check_reg(1,64'hffffffffffffffff);
    seq_step(enc_i(12'd2,0,0,2,7'h13)); check_reg(2,2);
    seq_step(enc_i(12'd7,0,0,0,7'h13)); check_reg(0,0);
    seq_step(enc_r(0,2,1,0,3)); check_reg(3,1);
    seq_step(enc_r(7'h20,2,1,0,3)); check_reg(3,64'hfffffffffffffffd);
    seq_step(enc_r(0,2,1,2,3)); check_reg(3,1);
    seq_step(enc_r(0,2,1,3,3)); check_reg(3,0);
    seq_step(enc_r(0,2,1,1,3)); check_reg(3,64'hfffffffffffffffc);
    seq_step(enc_r(0,2,1,5,3)); check_reg(3,64'h3fffffffffffffff);
    seq_step(enc_r(7'h20,2,1,5,3)); check_reg(3,64'hffffffffffffffff);
    seq_step(enc_r(0,2,1,4,3)); check_reg(3,64'hfffffffffffffffd);
    seq_step(enc_r(0,2,1,6,3)); check_reg(3,64'hffffffffffffffff);
    seq_step(enc_r(0,2,1,7,3)); check_reg(3,2);
    seq_step(enc_i(0,1,2,3,7'h13)); check_reg(3,1);
    seq_step(enc_i(0,1,3,3,7'h13)); check_reg(3,0);
    seq_step(enc_i(12'h00f,1,7,3,7'h13)); check_reg(3,15);
    seq_step(enc_i(12'h00f,2,6,3,7'h13)); check_reg(3,15);
    seq_step(enc_i(12'hfff,1,4,3,7'h13)); check_reg(3,0);
    seq_step(enc_i(12'h03f,2,1,3,7'h13)); check_reg(3,0);
    seq_step(enc_i(12'h03f,1,5,3,7'h13)); check_reg(3,1);
    seq_step(enc_i(12'h43f,1,5,3,7'h13)); check_reg(3,64'hffffffffffffffff);
    seq_step(32'h80000237); check_reg(4,64'hffffffff80000000);
    saved=pc; seq_step(32'h00001297); check_reg(5,saved+4096);
    step(enc_b(13'd8,1,1,0),pc+8);
    step(enc_b(13'd8,2,1,1),pc+8);
    step(enc_b(13'd8,2,1,4),pc+8);
    step(enc_b(13'd8,1,2,5),pc+8);
    step(enc_b(13'd8,1,2,6),pc+8);
    step(enc_b(13'd8,2,1,7),pc+8);
    step(enc_b(13'd2,2,1,0),pc+4); // untaken misaligned target allowed
    step(enc_b(13'h1ffc,1,1,0),pc-4);
    saved=pc; step(enc_j(21'd8,6),pc+8); check_reg(6,saved+4);
    saved=pc; step(enc_i(12'd1,6,0,7,7'h67),(saved-4)); check_reg(7,saved+4);
    // JALR clears bit zero; invalid target does not change rd.
    check_reg(7,saved+4);
    expect_fault(enc_j(21'd2,7)); check_reg(7,saved+4); check_reg(1,64'hffffffffffffffff);
    restart(); expect_fault(32'hffffffff); check_reg(1,0);
    restart(); expect_fault(enc_i(12'h080,0,1,1,7'h13)); check_reg(1,0);
    restart(); expect_fault(enc_r(7'h01,0,0,0,1)); check_reg(1,0);
    restart(); expect_fault(enc_i(12'd2,0,0,1,7'h67)); check_reg(1,0);
    restart();
    // Word overflow, truncation, sign extension, and masked shift counts.
    seq_step(32'h800000b7); check_reg(1,64'hffffffff80000000);
    seq_step(enc_i(12'hfff,1,0,2,7'h1b)); check_reg(2,64'h000000007fffffff);
    seq_step(enc_i(12'd1,2,0,3,7'h1b)); check_reg(3,64'hffffffff80000000);
    seq_step(enc_i(12'd1,0,0,4,7'h13)); check_reg(4,1);
    seq_step(enc_i(12'd31,4,1,5,7'h1b)); check_reg(5,64'hffffffff80000000);
    seq_step(enc_i(12'd31,5,5,6,7'h1b)); check_reg(6,1);
    seq_step(enc_i(12'h41f,5,5,6,7'h1b)); check_reg(6,64'hffffffffffffffff);
    seq_step(enc_i(12'd0,5,5,6,7'h1b)); check_reg(6,64'hffffffff80000000);
    seq_step(enc_i(12'd63,0,0,7,7'h13)); check_reg(7,63);
    seq_step(enc_r(0,4,2,0,8)|32'h8); check_reg(8,64'hffffffff80000000);
    seq_step(enc_r(7'h20,4,1,0,8)|32'h8); check_reg(8,64'h000000007fffffff);
    seq_step(enc_r(0,7,4,1,8)|32'h8); check_reg(8,64'hffffffff80000000);
    seq_step(enc_r(0,7,5,5,8)|32'h8); check_reg(8,1);
    seq_step(enc_r(7'h20,7,5,5,8)|32'h8); check_reg(8,64'hffffffffffffffff);
    seq_step(enc_i(12'd7,0,0,0,7'h1b)); check_reg(0,0);
    seq_step(enc_i(12'd32,0,0,7,7'h13)); check_reg(7,32);
    seq_step(enc_r(0,7,5,5,8)|32'h8); check_reg(8,64'hffffffff80000000);
    expect_fault(enc_i(12'h020,4,1,8,7'h1b)); check_reg(8,64'hffffffff80000000);
    restart(); expect_fault(enc_i(12'h420,0,5,1,7'h1b)); check_reg(1,0);
    restart(); expect_fault(enc_i(12'h020,0,5,1,7'h1b)); check_reg(1,0);
    restart(); expect_fault(enc_i(12'h000,0,2,1,7'h1b)); check_reg(1,0);
    restart(); expect_fault(enc_r(7'h01,0,0,0,1)|32'h8); check_reg(1,0);
    restart(); expect_fault(enc_r(0,0,0,2,1)|32'h8); check_reg(1,0);
    $display("PASS: C01-B1a directed checks=%0d",checks);
    $finish;
  end
endmodule
