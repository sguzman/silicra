// Original C01-B2b machine-mode interrupt foundation; incomplete privileged ISA.
module c01_b2b(
  input wire clk, reset, instr_valid,
  input wire irq_software, irq_timer, irq_external,
  input wire [31:0] instr,
  input wire [4:0] debug_addr,
  output wire [63:0] debug_data,
  output reg [63:0] pc,
  output reg retire, fault, // fault is now a one-cycle trap notification
  output wire mem_valid, mem_write,
  output wire [63:0] mem_addr, mem_wdata,
  output wire [1:0] mem_size,
  input wire mem_ready, mem_error,
  input wire [63:0] mem_rdata
);
  reg [63:0] regs [0:31];
  wire [4:0] rs1 = instr[19:15], rs2 = instr[24:20], rd = instr[11:7];
  wire [63:0] a = rs1 == 0 ? 64'b0 : regs[rs1];
  wire [63:0] b = rs2 == 0 ? 64'b0 : regs[rs2];
  wire [63:0] imm_i = {{52{instr[31]}},instr[31:20]};
  wire [63:0] imm_u = {{32{instr[31]}},instr[31:12],12'b0};
  wire [63:0] imm_b = {{51{instr[31]}},instr[31],instr[7],instr[30:25],instr[11:8],1'b0};
  wire [63:0] imm_j = {{43{instr[31]}},instr[31],instr[19:12],instr[20],instr[30:21],1'b0};
  wire [2:0] f3 = instr[14:12];
  wire [6:0] f7 = instr[31:25];
  assign debug_data = debug_addr == 0 ? 64'b0 : regs[debug_addr];
  reg [63:0] next_pc, value;
  reg legal, write_rd, taken;
  reg [31:0] word_value;
  wire [63:0] imm_s = {{52{instr[31]}},instr[31:25],instr[11:7]};
  reg is_mem, store, pending;
  reg [63:0] address, pending_addr, pending_data;
  reg [1:0] size, pending_size;
  reg pending_write, pending_unsigned;
  reg [4:0] pending_rd;
  assign mem_valid = pending && !reset;
  assign mem_write = pending_write;
  assign mem_addr = pending_addr;
  assign mem_wdata = pending_data;
  assign mem_size = pending_size;
  function automatic [63:0] extend_load(input [63:0] data,input [1:0] width,input unsigned_load);
    case(width)
      0: extend_load={{56{!unsigned_load && data[7]}},data[7:0]};
      1: extend_load={{48{!unsigned_load && data[15]}},data[15:0]};
      2: extend_load={{32{!unsigned_load && data[31]}},data[31:0]};
      3: extend_load=data;
    endcase
  endfunction
  // M-only implementation: MPP fixed to M; level-sensitive machine interrupts.
  reg [63:0] mtvec, mscratch, mepc, mcause, mtval;
  reg mie_bit, mpie_bit;
  reg [63:0] mie;
  wire [63:0] mip = (irq_software ? 64'h8 : 64'h0) |
                    (irq_timer ? 64'h80 : 64'h0) |
                    (irq_external ? 64'h800 : 64'h0);
  wire [63:0] irq_pending = mie & mip;
  wire irq_take = mie_bit && (|irq_pending);
  wire [63:0] irq_cause = 64'h8000000000000000 |
                           (irq_pending[11] ? 64'd11 : irq_pending[3] ? 64'd3 : 64'd7);
  wire [63:0] mstatus = 64'h1800 | (mie_bit ? 64'h8 : 64'h0) | (mpie_bit ? 64'h80 : 64'h0);
  reg [63:0] csr_old, csr_new, csr_src, cause, trap_value;
  reg csr_known, csr_readonly, csr_write, csr_op, return_op, exception;
  wire [11:0] csr_addr = instr[31:20];
  task automatic enter_trap(input [63:0] why,input [63:0] tval);
    begin
      mepc<=pc; mcause<=why; mtval<=tval;
      mpie_bit<=mie_bit; mie_bit<=0;
      pc<=mtvec; fault<=1;
    end
  endtask
  integer i;
  always @* begin
    next_pc = pc + 64'd4;
    value = 0;
    legal = 1;
    write_rd = 0;
    taken = 0;
    word_value = 0;
    is_mem=0; store=0; address=0; size=0;
    csr_old=0; csr_new=0; csr_src=0; csr_known=1; csr_readonly=0;
    csr_write=0; csr_op=0; return_op=0; exception=0;
    cause=64'd2; trap_value={32'b0,instr};
    case(csr_addr)
      12'h300: csr_old=mstatus;
      12'h304: csr_old=mie;
      12'h305: csr_old=mtvec;
      12'h344: csr_old=mip;
      12'h340: csr_old=mscratch;
      12'h341: csr_old=mepc;
      12'h342: csr_old=mcause;
      12'h343: csr_old=mtval;
      12'hf14: begin csr_old=0; csr_readonly=1; end // mhartid = 0
      default: csr_known=0;
    endcase
    case (instr[6:0])
      7'h37: begin write_rd=1; value=imm_u; end
      7'h17: begin write_rd=1; value=pc+imm_u; end
      7'h6f: begin write_rd=1; value=pc+4; next_pc=pc+imm_j; end
      7'h67: begin
        legal=(f3==0); write_rd=1; value=pc+4;
        next_pc=(a+imm_i)&64'hfffffffffffffffe;
      end
      7'h63: begin
        case(f3)
          0: taken=(a==b);
          1: taken=(a!=b);
          4: taken=($signed(a)<$signed(b));
          5: taken=($signed(a)>=$signed(b));
          6: taken=(a<b);
          7: taken=(a>=b);
          default: legal=0;
        endcase
        if(taken) next_pc=pc+imm_b;
      end
      7'h13: begin
        write_rd=1;
        case(f3)
          0: value=a+imm_i;
          2: value={63'b0,($signed(a)<$signed(imm_i))};
          3: value={63'b0,(a<imm_i)};
          4: value=a^imm_i;
          6: value=a|imm_i;
          7: value=a&imm_i;
          1: begin legal=(instr[31:26]==0); value=a<<instr[25:20]; end
          5: begin
            case(instr[31:26])
              6'b000000: value=a>>instr[25:20];
              6'b010000: value=$signed(a)>>>instr[25:20];
              default: legal=0;
            endcase
          end
        endcase
      end
      7'h33: begin
        write_rd=1;
        case({f7,f3})
          {7'h00,3'd0}: value=a+b;
          {7'h20,3'd0}: value=a-b;
          {7'h00,3'd1}: value=a<<b[5:0];
          {7'h00,3'd2}: value={63'b0,($signed(a)<$signed(b))};
          {7'h00,3'd3}: value={63'b0,(a<b)};
          {7'h00,3'd4}: value=a^b;
          {7'h00,3'd5}: value=a>>b[5:0];
          {7'h20,3'd5}: value=$signed(a)>>>b[5:0];
          {7'h00,3'd6}: value=a|b;
          {7'h00,3'd7}: value=a&b;
          default: legal=0;
        endcase
      end
      7'h1b: begin
        write_rd=1;
        case(f3)
          0: word_value=a[31:0]+imm_i[31:0];
          1: begin legal=(f7==0); word_value=a[31:0]<<instr[24:20]; end
          5: case(f7)
            7'h00: word_value=a[31:0]>>instr[24:20];
            7'h20: word_value=$signed(a[31:0])>>>instr[24:20];
            default: legal=0;
          endcase
          default: legal=0;
        endcase
        value={{32{word_value[31]}},word_value};
      end
      7'h3b: begin
        write_rd=1;
        case({f7,f3})
          {7'h00,3'd0}: word_value=a[31:0]+b[31:0];
          {7'h20,3'd0}: word_value=a[31:0]-b[31:0];
          {7'h00,3'd1}: word_value=a[31:0]<<b[4:0];
          {7'h00,3'd5}: word_value=a[31:0]>>b[4:0];
          {7'h20,3'd5}: word_value=$signed(a[31:0])>>>b[4:0];
          default: legal=0;
        endcase
        value={{32{word_value[31]}},word_value};
      end
      7'h03: begin
        is_mem=1; address=a+imm_i; size=f3[1:0];
        legal=(f3!=3'd7);
      end
      7'h23: begin
        is_mem=1; store=1; address=a+imm_s; size=f3[1:0];
        legal=!f3[2];
      end
      7'h0f: begin
        // Single outstanding ordered memory, no buffering; FENCE is a no-op.
        legal=(f3==0);
      end
      7'h73: begin
        if(instr==32'h00000073) begin exception=1; cause=11; trap_value=0; end
        else if(instr==32'h00100073) begin exception=1; cause=3; trap_value=pc; end
        else if(instr==32'h30200073) begin return_op=1; next_pc=mepc; end
        else if(f3!=0 && f3!=4) begin
          csr_op=1; write_rd=1; value=csr_old;
          csr_src=f3[2] ? {59'b0,rs1} : a;
          case(f3[1:0])
            1: begin csr_new=csr_src; csr_write=1; end
            2: begin csr_new=csr_old|csr_src; csr_write=(rs1!=0); end
            3: begin csr_new=csr_old&~csr_src; csr_write=(rs1!=0); end
            default: legal=0;
          endcase
          if(!csr_known || (csr_readonly && csr_write)) legal=0;
        end else legal=0;
      end
      default: legal=0;
    endcase
    if(legal && is_mem && ((address & ((64'd1 << size)-1))!=0)) begin
      exception=1; cause=store ? 64'd6 : 64'd4; trap_value=address;
    end
    if(legal && next_pc[1:0]!=0) begin
      exception=1; cause=0; trap_value=next_pc;
    end
  end
  always @(posedge clk) begin
    if(reset) begin
      pc<=64'h80000000;
      retire<=0; fault<=0;
      mtvec<=64'h80000100; mscratch<=0; mepc<=0; mcause<=0; mtval<=0;
      mie_bit<=0; mpie_bit<=0; mie<=0;
      pending<=0; pending_addr<=0; pending_data<=0; pending_size<=0;
      pending_write<=0; pending_unsigned<=0; pending_rd<=0;
      for(i=0;i<32;i=i+1) regs[i]<=0;
    end else begin
      retire<=0; fault<=0;
      if(pending) begin
        if(mem_ready) begin
          pending<=0;
          if(mem_error) enter_trap(pending_write ? 64'd7 : 64'd5,pending_addr);
          else begin
            pc<=pc+64'd4; retire<=1;
            if(!pending_write && pending_rd!=0)
              regs[pending_rd]<=extend_load(mem_rdata,pending_size,pending_unsigned);
          end
        end
      end else if(irq_take) begin
        enter_trap(irq_cause,64'd0);
      end else if(instr_valid) begin
        if(!legal) enter_trap(64'd2,{32'b0,instr});
        else if(exception) enter_trap(cause,trap_value);
        else if(is_mem) begin
          pending<=1; pending_addr<=address; pending_data<=b;
          pending_size<=size; pending_write<=store;
          pending_unsigned<=f3[2]; pending_rd<=rd;
        end else begin
          pc<=next_pc; retire<=1;
          if(return_op) begin mie_bit<=mpie_bit; mpie_bit<=1; end
          if(csr_op && csr_write) case(csr_addr)
            12'h300: begin mie_bit<=csr_new[3]; mpie_bit<=csr_new[7]; end
            12'h304: mie<=csr_new & 64'h888;
            12'h344: ; // all exposed pending bits reflect external inputs
            12'h305: mtvec<={csr_new[63:2],2'b00};
            12'h340: mscratch<=csr_new;
            12'h341: mepc<={csr_new[63:2],2'b00};
            12'h342: mcause<=csr_new;
            12'h343: mtval<=csr_new;
            default: ;
          endcase
          if(write_rd && rd!=0) regs[rd]<=value;
        end
      end
    end
  end
endmodule
