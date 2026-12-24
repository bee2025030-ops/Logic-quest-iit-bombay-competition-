// alu_decoder.v - ALU decoder

module alu_decoder (
    input            opb5,
    input      [2:0] funct3,
    input            funct7b5,
    input      [1:0] ALUOp,
    output reg [3:0] ALUControl
);

// ALUControl
// 0000 ADD
// 0001 SUB
// 0010 AND
// 0011 OR
// 0100 XOR
// 0101 SLT
// 0110 SLL
// 0111 SRL
// 1000 SRA
// 1001 SLTU

always @(*) begin

    case (ALUOp)

        // Address calculation
        2'b00:
            ALUControl = 4'b0000;

        // Branch
        2'b01:
            ALUControl = 4'b0001;

        // R-type / I-type ALU
        default: begin

            case (funct3)

                // ADD / SUB / ADDI
                3'b000: begin
                    if (funct7b5 && opb5)
                        ALUControl = 4'b0001;
                    else
                        ALUControl = 4'b0000;
                end

                // SLL / SLLI
                3'b001:
                    ALUControl = 4'b0110;

                // SLT / SLTI
                3'b010:
                    ALUControl = 4'b0101;

                // SLTU / SLTIU
                3'b011:
                    ALUControl = 4'b1001;

                // XOR / XORI
                3'b100:
                    ALUControl = 4'b0100;

                // SRL / SRA / SRLI / SRAI
                3'b101: begin
                    if (funct7b5)
                        ALUControl = 4'b1000;
                    else
                        ALUControl = 4'b0111;
                end

                // OR / ORI
                3'b110:
                    ALUControl = 4'b0011;

                // AND / ANDI
                3'b111:
                    ALUControl = 4'b0010;

                default:
                    ALUControl = 4'b0000;

            endcase
        end

    endcase
end

endmodule