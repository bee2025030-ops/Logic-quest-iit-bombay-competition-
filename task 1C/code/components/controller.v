// controller.v - CPU controller

module controller (
    input  [6:0] op,
    input  [2:0] funct3,
    input        funct7b5,

    input        Zero,
    input        Less,
    input        LessU,

    output [1:0] ResultSrc,
    output       MemWrite,
    output       PCSrc,
    output       ALUSrc,
    output       ALUSrcA,
    output       RegWrite,
    output       Jump,
    output       Jalr,
    output [2:0] ImmSrc,
    output [3:0] ALUControl
);

wire [1:0] ALUOp;
wire       Branch;


// Main decoder
main_decoder md (
    op,
    ResultSrc,
    MemWrite,
    Branch,
    ALUSrc,
    ALUSrcA,
    RegWrite,
    Jump,
    Jalr,
    ImmSrc,
    ALUOp
);


// ALU decoder
alu_decoder ad (
    op[5],
    funct3,
    funct7b5,
    ALUOp,
    ALUControl
);


// --------------------------------------------------------
// PC source selection
//
// BEQ  : Zero
// BNE  : !Zero
// BLT  : Less
// BGE  : !Less
// BLTU : LessU
// BGEU : !LessU
//
// Jump and JALR always change PC.
// --------------------------------------------------------

assign PCSrc =
       Jump |
       Jalr |
       (Branch &&
       (
          (funct3 == 3'b000 &&  Zero)  ||
          (funct3 == 3'b001 && !Zero)  ||
          (funct3 == 3'b100 &&  Less)  ||
          (funct3 == 3'b101 && !Less)  ||
          (funct3 == 3'b110 &&  LessU) ||
          (funct3 == 3'b111 && !LessU)
       ));

endmodule