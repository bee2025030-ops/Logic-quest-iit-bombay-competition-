// alu.v

module alu #(parameter WIDTH = 32) (

    input  [WIDTH-1:0] a,
    input  [WIDTH-1:0] b,

    input  [3:0] alu_ctrl,

    output reg [WIDTH-1:0] alu_out,

    output zero

);

    always @(*) begin

        case (alu_ctrl)

            // ADD
            4'b0000:
                alu_out = a + b;


            // SUB
            4'b0001:
                alu_out = a - b;


            // AND
            4'b0010:
                alu_out = a & b;


            // OR
            4'b0011:
                alu_out = a | b;


            // SLT signed
            4'b0100:
                alu_out =
                    ($signed(a) < $signed(b)) ?
                    {{(WIDTH-1){1'b0}},1'b1} :
                    {WIDTH{1'b0}};


            // SLTU unsigned
            4'b0101:
                alu_out =
                    (a < b) ?
                    {{(WIDTH-1){1'b0}},1'b1} :
                    {WIDTH{1'b0}};


            // XOR
            4'b0110:
                alu_out = a ^ b;


            // SLL
            4'b0111:
                alu_out = a << b[4:0];


            // SRL
            4'b1000:
                alu_out = a >> b[4:0];


            // SRA
            4'b1001:
                alu_out = $signed(a) >>> b[4:0];


            default:
                alu_out = {WIDTH{1'b0}};

        endcase

    end


    assign zero = (alu_out == {WIDTH{1'b0}});

endmodule