// alu_decoder.v
//
// ALU control codes
//
// 0000 ADD
// 0001 SUB
// 0010 AND
// 0011 OR
// 0100 SLT
// 0101 SLTU
// 0110 XOR
// 0111 SLL
// 1000 SRL
// 1001 SRA

module alu_decoder (

    input        opb5,
    input  [2:0] funct3,
    input        funct7b5,
    input  [1:0] ALUOp,

    output reg [3:0] ALUControl

);

    always @(*) begin

        case (ALUOp)

            // ----------------------------------------------------
            // Loads / stores / JALR address calculation
            // ----------------------------------------------------

            2'b00:
                ALUControl = 4'b0000;       // ADD


            // ----------------------------------------------------
            // Branches
            //
            // BEQ / BNE  -> SUB
            // BLT / BGE  -> SLT
            // BLTU/BGEU  -> SLTU
            //
            // This reuses the ALU comparison hardware instead of
            // creating separate 32-bit comparators in datapath.
            // ----------------------------------------------------

            2'b01: begin

                case (funct3[2:1])

                    // BLT / BGE
                    2'b10:
                        ALUControl = 4'b0100;   // SLT

                    // BLTU / BGEU
                    2'b11:
                        ALUControl = 4'b0101;   // SLTU

                    // BEQ / BNE
                    default:
                        ALUControl = 4'b0001;   // SUB

                endcase

            end


            // ----------------------------------------------------
            // R-type / I-type ALU
            // ----------------------------------------------------

            default: begin

                case (funct3)

                    // ADD / SUB / ADDI
                    3'b000: begin

                        if (opb5 && funct7b5)
                            ALUControl = 4'b0001;   // SUB

                        else
                            ALUControl = 4'b0000;   // ADD

                    end


                    // SLL / SLLI
                    3'b001:
                        ALUControl = 4'b0111;


                    // SLT / SLTI
                    3'b010:
                        ALUControl = 4'b0100;


                    // SLTU / SLTIU
                    3'b011:
                        ALUControl = 4'b0101;


                    // XOR / XORI
                    3'b100:
                        ALUControl = 4'b0110;


                    // SRL / SRA / SRLI / SRAI
                    3'b101: begin

                        if (funct7b5)
                            ALUControl = 4'b1001;   // SRA

                        else
                            ALUControl = 4'b1000;   // SRL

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