// main_decoder.v - main control decoder

module main_decoder (
    input  [6:0] op,

    output reg [1:0] ResultSrc,
    output reg       MemWrite,
    output reg       Branch,
    output reg       ALUSrc,
    output reg       ALUSrcA,
    output reg       RegWrite,
    output reg       Jump,
    output reg       Jalr,
    output reg [2:0] ImmSrc,
    output reg [1:0] ALUOp
);

always @(*) begin

    // Default values
    ResultSrc = 2'b00;
    MemWrite  = 1'b0;
    Branch    = 1'b0;
    ALUSrc    = 1'b0;
    ALUSrcA   = 1'b0;
    RegWrite  = 1'b0;
    Jump      = 1'b0;
    Jalr      = 1'b0;
    ImmSrc    = 3'b000;
    ALUOp     = 2'b00;

    case (op)

        // ------------------------------------------------
        // LOAD
        // LB LH LW LBU LHU
        // ------------------------------------------------
        7'b0000011: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b000;
            ALUSrc    = 1'b1;
            ResultSrc = 2'b01;
            ALUOp     = 2'b00;
        end

        // ------------------------------------------------
        // STORE
        // SB SH SW
        // ------------------------------------------------
        7'b0100011: begin
            ImmSrc   = 3'b001;
            ALUSrc   = 1'b1;
            MemWrite = 1'b1;
            ALUOp    = 2'b00;
        end

        // ------------------------------------------------
        // R-TYPE
        // ADD SUB SLL SLT SLTU XOR SRL SRA OR AND
        // ------------------------------------------------
        7'b0110011: begin
            RegWrite = 1'b1;
            ALUOp    = 2'b10;
        end

        // ------------------------------------------------
        // BRANCH
        // BEQ BNE BLT BGE BLTU BGEU
        // ------------------------------------------------
        7'b1100011: begin
            ImmSrc = 3'b010;
            Branch = 1'b1;
            ALUOp  = 2'b01;
        end

        // ------------------------------------------------
        // I-TYPE ALU
        // ADDI SLLI SLTI SLTIU XORI SRLI SRAI ORI ANDI
        // ------------------------------------------------
        7'b0010011: begin
            RegWrite = 1'b1;
            ImmSrc   = 3'b000;
            ALUSrc   = 1'b1;
            ALUOp    = 2'b10;
        end

        // ------------------------------------------------
        // JAL
        // ------------------------------------------------
        7'b1101111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b011;
            ResultSrc = 2'b10;
            Jump      = 1'b1;
            ALUOp     = 2'b00;
        end

        // ------------------------------------------------
        // LUI
        // ------------------------------------------------
        7'b0110111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b100;
            ResultSrc = 2'b11;
            ALUOp     = 2'b00;
        end

        // ------------------------------------------------
        // AUIPC
        // ------------------------------------------------
        7'b0010111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b100;
            ALUSrc    = 1'b1;
            ALUSrcA   = 1'b1;
            ResultSrc = 2'b00;
            ALUOp     = 2'b00;
        end

        // ------------------------------------------------
        // JALR
        // ------------------------------------------------
        7'b1100111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b000;
            ALUSrc    = 1'b1;
            ResultSrc = 2'b10;
            Jalr      = 1'b1;
            ALUOp     = 2'b00;
        end

        default: begin
        end

    endcase
end

endmodule