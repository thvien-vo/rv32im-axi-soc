// alu: RV32I arithmetic logic unit (add, sub, and, or, xor, sll, srl, sra, slt, sltu)
// Author: Vo Nguyen Thanh Vien
module alu #(parameter WIDTH = 32)(
    input logic [3:0] alu_sel,
    input logic [WIDTH-1:0] operand_a,
    input logic [WIDTH-1:0] operand_b,
    output logic [WIDTH-1:0] alu_data
);

logic [WIDTH-1:0] result;
logic [$clog2(WIDTH)-1:0] shamt;   // shift amount: low 5 bits of operand_b when WIDTH = 32
logic [WIDTH-1:0] add_w, sub_w, and_w, or_w, xor_w, sll_w, srl_w, sra_w, slt_w, sltu_w;

always_comb begin
    shamt = operand_b[$clog2(WIDTH)-1:0];
    add_w = operand_a + operand_b;
    sub_w = operand_a - operand_b;
    and_w = operand_a & operand_b;
    or_w = operand_a | operand_b;
    xor_w = operand_a ^ operand_b;
    sll_w = operand_a << operand_b;
    srl_w = operand_a >> operand_b;
    sra_w = $signed(operand_a) >>> shamt;
    slt_w = ($signed(operand_a) < $signed(operand_b)) ? 1 : 0;
    sltu_w = (operand_a < operand_b) ? 1 : 0;
end

always_comb begin 
    unique case (alu_sel)
        4'b0000: result = add_w;
        4'b0001: result = sub_w;
        4'b0010: result = and_w;
        4'b0011: result = or_w;
        4'b0100: result = xor_w;
        4'b0101: result = sll_w;
        4'b0110: result = srl_w;
        4'b0111: result = sra_w;
        4'b1000: result = slt_w;
        4'b1001: result = sltu_w;
        default: result = '0;
    endcase
end

assign alu_data = result;

endmodule
