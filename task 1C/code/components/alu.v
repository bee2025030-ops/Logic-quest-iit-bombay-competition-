// alu.v - ALU module

module alu #(parameter WIDTH = 32) (
    input       [WIDTH-1:0] a, b,
    input       [3:0] alu_ctrl,
    output reg  [WIDTH-1:0] alu_out,
    output      zero,
    output      less,
    output      less_unsigned
);

always @(*) begin
    case (alu_ctrl)

        4'b0000:
            alu_out = a + b;                       // ADD

        4'b0001:
            alu_out = a - b;                       // SUB

        4'b0010:
            alu_out = a & b;                       // AND

        4'b0011:
            alu_out = a | b;                       // OR

        4'b0100:
            alu_out = a ^ b;                       // XOR

        4'b0101:
            alu_out = ($signed(a) < $signed(b)) ?
                      32'd1 : 32'd0;                // SLT

        4'b0110:
            alu_out = a << b[4:0];                  // SLL

        4'b0111:
            alu_out = a >> b[4:0];                  // SRL

        4'b1000:
            alu_out = $signed(a) >>> b[4:0];         // SRA

        4'b1001:
            alu_out = (a < b) ?
                      32'd1 : 32'd0;                // SLTU

        default:
            alu_out = 32'b0;

    endcase
end

// Branch comparison signals
assign zero          = (a == b);
assign less          = ($signed(a) < $signed(b));
assign less_unsigned = (a < b);

endmodule