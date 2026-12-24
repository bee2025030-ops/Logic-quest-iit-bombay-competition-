
 // main_decoder.v - logic for main decoder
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

    // Default control signals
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

        // Load word
        7'b0000011: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b000;  // I-type
            ALUSrc    = 1'b1;
            ResultSrc = 2'b01;   // ReadData
            ALUOp     = 2'b00;
        end

        // Store word
        7'b0100011: begin
            ImmSrc   = 3'b001;   // S-type
            ALUSrc   = 1'b1;
            MemWrite = 1'b1;
            ALUOp    = 2'b00;
        end

        // R-type instructions
        7'b0110011: begin
            RegWrite = 1'b1;
            ALUOp    = 2'b10;
        end

        // Branch equal
        7'b1100011: begin
            ImmSrc = 3'b010;     // B-type
            Branch = 1'b1;
            ALUOp  = 2'b01;
        end

        // I-type ALU instructions
        7'b0010011: begin
            RegWrite = 1'b1;
            ImmSrc   = 3'b000;   // I-type
            ALUSrc   = 1'b1;
            ALUOp    = 2'b10;
        end

        // JAL
        7'b1101111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b011;  // J-type
            ResultSrc = 2'b10;   // PC + 4
            Jump      = 1'b1;
            ALUOp     = 2'b00;
        end

        // LUI: Load Upper Immediate
        7'b0110111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b100;  // U-type
            ResultSrc = 2'b11;   // Immediate directly
            ALUOp     = 2'b00;
        end

        // AUIPC: Add Upper Immediate to PC
        7'b0010111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b100;  // U-type
            ALUSrc    = 1'b1;    // ALU input B = immediate
            ALUSrcA   = 1'b1;    // ALU input A = PC
            ResultSrc = 2'b00;   // ALU result
            ALUOp     = 2'b00;   // Addition
        end

        // JALR: Jump and Link Register
        7'b1100111: begin
            RegWrite  = 1'b1;
            ImmSrc    = 3'b000;  // I-type immediate
            ALUSrc    = 1'b1;    // ALU input B = immediate
            ResultSrc = 2'b10;   // PC + 4 to rd
            Jalr      = 1'b1;
            ALUOp     = 2'b00;   // Addition
        end

        default: begin
            // Keep all default control signals
        end

    endcase
end

endmodule