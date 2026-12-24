// controller.v
// Combined control + ALU decoder
//
// This version combines main_decoder and alu_decoder
// into one combinational block to reduce duplicated
// decode logic and Logic Element usage.
//
// Verilog-2001 compatible

module controller (

    input [6:0] op,
    input [2:0] funct3,
    input       funct7b5,

    output reg [1:0] ResultSrc,

    output reg       MemWrite,
    output reg       ALUSrc,

    output reg       RegWrite,
    output reg       Branch,
    output reg       Jump,
    output reg       Jalr,

    output reg [1:0] ImmSrc,

    output reg [3:0] ALUControl

);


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

    always @(*) begin

        // --------------------------------------------------------
        // Safe defaults
        // --------------------------------------------------------

        ResultSrc = 2'b00;

        MemWrite  = 1'b0;
        ALUSrc    = 1'b0;

        RegWrite  = 1'b0;
        Branch    = 1'b0;
        Jump      = 1'b0;
        Jalr      = 1'b0;

        ImmSrc    = 2'b00;

        ALUControl = 4'b0000;


        // ========================================================
        // LOAD
        // ========================================================

        case (op)

            7'b0000011: begin

                RegWrite   = 1'b1;
                ALUSrc     = 1'b1;
                ResultSrc  = 2'b01;
                ImmSrc     = 2'b00;

                // address = rs1 + immediate
                ALUControl = 4'b0000;

            end


            // ====================================================
            // STORE
            // ====================================================

            7'b0100011: begin

                RegWrite   = 1'b0;
                ALUSrc     = 1'b1;
                MemWrite   = 1'b1;
                ImmSrc     = 2'b01;

                // address = rs1 + immediate
                ALUControl = 4'b0000;

            end


            // ====================================================
            // R-TYPE
            // ====================================================

            7'b0110011: begin

                RegWrite   = 1'b1;
                ALUSrc     = 1'b0;
                ResultSrc  = 2'b00;
                ImmSrc     = 2'b00;

                case (funct3)

                    // ADD / SUB
                    3'b000: begin

                        if (funct7b5)
                            ALUControl = 4'b0001;   // SUB
                        else
                            ALUControl = 4'b0000;   // ADD

                    end

                    // SLL
                    3'b001:
                        ALUControl = 4'b0111;

                    // SLT
                    3'b010:
                        ALUControl = 4'b0100;

                    // SLTU
                    3'b011:
                        ALUControl = 4'b0101;

                    // XOR
                    3'b100:
                        ALUControl = 4'b0110;

                    // SRL / SRA
                    3'b101: begin

                        if (funct7b5)
                            ALUControl = 4'b1001;   // SRA
                        else
                            ALUControl = 4'b1000;   // SRL

                    end

                    // OR
                    3'b110:
                        ALUControl = 4'b0011;

                    // AND
                    3'b111:
                        ALUControl = 4'b0010;

                    default:
                        ALUControl = 4'b0000;

                endcase

            end


            // ====================================================
            // BRANCH
            // ====================================================

            7'b1100011: begin

                RegWrite   = 1'b0;
                ALUSrc     = 1'b0;
                ResultSrc  = 2'b00;

                Branch     = 1'b1;
                ImmSrc     = 2'b10;

                // Reuse ALU comparison hardware
                //
                // BEQ/BNE   -> SUB
                // BLT/BGE   -> SLT
                // BLTU/BGEU -> SLTU

                case (funct3)

                    3'b000: begin
                        // BEQ
                        ALUControl = 4'b0001;
                    end

                    3'b001: begin
                        // BNE
                        ALUControl = 4'b0001;
                    end

                    3'b100: begin
                        // BLT
                        ALUControl = 4'b0100;
                    end

                    3'b101: begin
                        // BGE
                        ALUControl = 4'b0100;
                    end

                    3'b110: begin
                        // BLTU
                        ALUControl = 4'b0101;
                    end

                    3'b111: begin
                        // BGEU
                        ALUControl = 4'b0101;
                    end

                    default:
                        ALUControl = 4'b0001;

                endcase

            end


            // ====================================================
            // I-TYPE ALU
            // ====================================================

            7'b0010011: begin

                RegWrite   = 1'b1;
                ALUSrc     = 1'b1;
                ResultSrc  = 2'b00;
                ImmSrc     = 2'b00;

                case (funct3)

                    // ADDI
                    3'b000: begin
                        ALUControl = 4'b0000;
                    end

                    // SLLI
                    3'b001: begin
                        ALUControl = 4'b0111;
                    end

                    // SLTI
                    3'b010: begin
                        ALUControl = 4'b0100;
                    end

                    // SLTIU
                    3'b011: begin
                        ALUControl = 4'b0101;
                    end

                    // XORI
                    3'b100: begin
                        ALUControl = 4'b0110;
                    end

                    // SRLI / SRAI
                    3'b101: begin

                        if (funct7b5)
                            ALUControl = 4'b1001;
                        else
                            ALUControl = 4'b1000;

                    end

                    // ORI
                    3'b110: begin
                        ALUControl = 4'b0011;
                    end

                    // ANDI
                    3'b111: begin
                        ALUControl = 4'b0010;
                    end

                    default:
                        ALUControl = 4'b0000;

                endcase

            end


            // ====================================================
            // JAL
            // ====================================================

            7'b1101111: begin

                RegWrite   = 1'b1;
                ResultSrc  = 2'b10;

                Jump       = 1'b1;
                ImmSrc     = 2'b11;

                // Not used for JAL result selection,
                // but keep ADD as safe ALU operation.
                ALUControl = 4'b0000;

            end


            // ====================================================
            // JALR
            // ====================================================

            7'b1100111: begin

                RegWrite   = 1'b1;
                ALUSrc     = 1'b1;
                ResultSrc  = 2'b10;

                Jalr       = 1'b1;
                ImmSrc     = 2'b00;

                // JALR target:
                // rs1 + immediate
                ALUControl = 4'b0000;

            end


            // ====================================================
            // LUI
            // ====================================================

            7'b0110111: begin

                RegWrite   = 1'b1;
                ResultSrc  = 2'b00;

                // UImmE is handled directly by datapath.
                ALUControl = 4'b0000;

            end


            // ====================================================
            // AUIPC
            // ====================================================

            7'b0010111: begin

                RegWrite   = 1'b1;
                ResultSrc  = 2'b00;

                // PCE + UImmE is handled by datapath.
                ALUControl = 4'b0000;

            end


            // ====================================================
            // DEFAULT
            // ====================================================

            default: begin

                ResultSrc  = 2'b00;

                MemWrite   = 1'b0;
                ALUSrc     = 1'b0;

                RegWrite   = 1'b0;
                Branch     = 1'b0;
                Jump       = 1'b0;
                Jalr       = 1'b0;

                ImmSrc     = 2'b00;

                ALUControl = 4'b0000;

            end

        endcase

    end

endmodule