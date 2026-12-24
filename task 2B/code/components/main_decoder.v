// main_decoder.v

module main_decoder (

    input  [6:0] op,
    input  [2:0] funct3,

    output [1:0] ResultSrc,

    output MemWrite,
    output Branch,
    output ALUSrc,

    output RegWrite,
    output Jump,
    output Jalr,

    output [1:0] ImmSrc,
    output [1:0] ALUOp

);

    reg [11:0] controls;


    always @(*) begin

        casez (op)

            // Load
            // RegWrite ImmSrc ALUSrc MemWrite ResultSrc ALUOp Jump Jalr Branch
            7'b0000011:
                controls = 12'b1_00_1_0_01_00_0_0_0;

            // Store
            7'b0100011:
                controls = 12'b0_01_1_1_00_00_0_0_0;

            // R-type
            7'b0110011:
                controls = 12'b1_xx_0_0_00_10_0_0_0;

            // Branch
            7'b1100011:
                controls = 12'b0_10_0_0_00_01_0_0_1;

            // I-type ALU
            7'b0010011:
                controls = 12'b1_00_1_0_00_10_0_0_0;

            // JAL
            7'b1101111:
                controls = 12'b1_11_0_0_10_00_1_0_0;

            // JALR
            7'b1100111:
                controls = 12'b1_00_1_0_10_00_0_1_0;

            // LUI / AUIPC
            7'b0?10111:
                controls = 12'b1_xx_x_0_00_xx_0_0_0;

            default:
                controls = 12'b0_00_0_0_00_00_0_0_0;

        endcase

    end


    assign {
        RegWrite,
        ImmSrc,
        ALUSrc,
        MemWrite,
        ResultSrc,
        ALUOp,
        Jump,
        Jalr,
        Branch
    } = controls;

endmodule