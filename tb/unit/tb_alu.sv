// tb_alu: self-checking testbench for alu (directed corner cases + random test against a reference model)
// Author: Vo Nguyen Thanh Vien
`timescale 1ns/1ps

module tb_alu;

localparam int W = 32;
localparam int N_RANDOM = 1000;

// ALU operation codes (must match the case items in alu.sv)
localparam logic [3:0] ALU_ADD  = 4'b0000;
localparam logic [3:0] ALU_SUB  = 4'b0001;
localparam logic [3:0] ALU_AND  = 4'b0010;
localparam logic [3:0] ALU_OR   = 4'b0011;
localparam logic [3:0] ALU_XOR  = 4'b0100;
localparam logic [3:0] ALU_SLL  = 4'b0101;
localparam logic [3:0] ALU_SRL  = 4'b0110;
localparam logic [3:0] ALU_SRA  = 4'b0111;
localparam logic [3:0] ALU_SLT  = 4'b1000;
localparam logic [3:0] ALU_SLTU = 4'b1001;

logic [3:0]   alu_sel;
logic [W-1:0] operand_a;
logic [W-1:0] operand_b;
logic [W-1:0] alu_data;
int errors = 0;

alu #(.WIDTH(W)) dut (
    .alu_sel(alu_sel),
    .operand_a(operand_a),
    .operand_b(operand_b),
    .alu_data(alu_data)
);

// Reference model: what the ALU should output, written independently of the RTL
function automatic logic [W-1:0] ref_alu(
    input logic [3:0]   sel,
    input logic [W-1:0] a,
    input logic [W-1:0] b
);
    logic [4:0] sh;
    sh = b[4:0];
    case (sel)
        ALU_ADD:  ref_alu = a + b;
        ALU_SUB:  ref_alu = a - b;
        ALU_AND:  ref_alu = a & b;
        ALU_OR:   ref_alu = a | b;
        ALU_XOR:  ref_alu = a ^ b;
        ALU_SLL:  ref_alu = a << sh;
        ALU_SRL:  ref_alu = a >> sh;
        ALU_SRA:  ref_alu = W'($signed(a) >>> sh);
        ALU_SLT:  ref_alu = ($signed(a) < $signed(b)) ? W'(1) : W'(0);
        ALU_SLTU: ref_alu = (a < b) ? W'(1) : W'(0);
        default:  ref_alu = '0;
    endcase
endfunction

// Apply one operation, wait for the combinational logic to settle, compare with the expected value
task automatic check(
    input logic [3:0]   sel,
    input logic [W-1:0] a,
    input logic [W-1:0] b,
    input logic [W-1:0] exp_data,
    input string        name
);
    alu_sel   = sel;
    operand_a = a;
    operand_b = b;
    #1;
    if (alu_data !== exp_data) begin
        $display("ERROR %s: sel=%b a=%h b=%h expected=%h got=%h",
                 name, sel, a, b, exp_data, alu_data);
        errors++;
    end
endtask

int unsigned seed;
logic [3:0]   r_sel;
logic [W-1:0] r_a, r_b;

initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_alu);
    // ---------------- Directed corner cases ----------------
    // F1: ADD, including unsigned overflow (wrap-around)
    check(ALU_ADD,  32'h0000_0005, 32'h0000_0003, 32'h0000_0008, "ROW 0: add 5 + 3");
    check(ALU_ADD,  32'hFFFF_FFFF, 32'h0000_0001, 32'h0000_0000, "ROW 1: add overflow wraps to 0");
    // F2: SUB, result negative
    check(ALU_SUB,  32'h0000_0003, 32'h0000_0005, 32'hFFFF_FFFE, "ROW 2: sub 3 - 5 = -2");
    // F3: logic operations
    check(ALU_AND,  32'hF0F0_1234, 32'h0FF0_FFFF, 32'h00F0_1234, "ROW 3: and");
    check(ALU_OR,   32'hF0F0_0000, 32'h0F0F_0000, 32'hFFFF_0000, "ROW 4: or");
    check(ALU_XOR,  32'hAAAA_AAAA, 32'hFFFF_FFFF, 32'h5555_5555, "ROW 5: xor");
    // F4: shifts use only b[4:0]
    check(ALU_SLL,  32'h0000_0001, 32'h0000_0004, 32'h0000_0010, "ROW 6: sll by 4");
    check(ALU_SLL,  32'h0000_0001, 32'h0000_0021, 32'h0000_0002, "ROW 7: sll by 33 -> uses 1");
    check(ALU_SRL,  32'h8000_0000, 32'h0000_0004, 32'h0800_0000, "ROW 8: srl negative fills 0");
    // F5: SRA keeps the sign bit
    check(ALU_SRA,  32'h8000_0000, 32'h0000_0004, 32'hF800_0000, "ROW 9: sra negative fills 1");
    check(ALU_SRA,  32'h4000_0000, 32'h0000_0004, 32'h0400_0000, "ROW 10: sra positive fills 0");
    // F6: SLT signed vs SLTU unsigned
    check(ALU_SLT,  32'hFFFF_FFFF, 32'h0000_0001, 32'h0000_0001, "ROW 11: slt -1 < 1 is true");
    check(ALU_SLTU, 32'hFFFF_FFFF, 32'h0000_0001, 32'h0000_0000, "ROW 12: sltu 0xFFFFFFFF < 1 is false");
    check(ALU_SLT,  32'h0000_0007, 32'h0000_0007, 32'h0000_0000, "ROW 13: slt equal is false");
    // F7: unused code -> default 0
    check(4'b1111,  32'h1234_5678, 32'h1111_1111, 32'h0000_0000, "ROW 14: unused code gives 0");

    // ---------------- Random test against the reference model ----------------
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    $display("Random test: %0d operations, seed = %0d", N_RANDOM, seed);
    void'($urandom(seed));
    for (int i = 0; i < N_RANDOM; i++) begin
        r_sel = 4'($urandom_range(0, 9));
        r_a   = $urandom;
        r_b   = $urandom;
        check(r_sel, r_a, r_b, ref_alu(r_sel, r_a, r_b), $sformatf("RANDOM %0d", i));
    end

    if (errors == 0) $display("TEST PASSED");
    else             $display("TEST FAILED: %0d error(s)", errors);
    $finish;
end

endmodule
