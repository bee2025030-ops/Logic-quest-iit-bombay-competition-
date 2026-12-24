
 // datapath.v - single-cycle RISC-V datapath

module datapath (
    input         clk,
    input         reset,

    input  [1:0]  ResultSrc,
    input         PCSrc,
    input         ALUSrc,
    input         ALUSrcA,
    input         RegWrite,
    input  [2:0]  ImmSrc,
    input  [2:0]  ALUControl,
    input         Jalr,

    output        Zero,
    output [31:0] PC,
    input  [31:0] Instr,

    output [31:0] Mem_WrAddr,
    output [31:0] Mem_WrData,
    input  [31:0] ReadData,
    output [31:0] Result
);

// --------------------------------------------------
// Internal wires
// --------------------------------------------------

wire [31:0] PCNext;
wire [31:0] PCPlus4;
wire [31:0] PCTarget;
wire [31:0] PCJumpTarget;

wire [31:0] ImmExt;
wire [31:0] SrcA;
wire [31:0] SrcASelected;
wire [31:0] SrcB;
wire [31:0] WriteData;
wire [31:0] ALUResult;
wire [31:0] JalrTarget;

// --------------------------------------------------
// Program Counter logic
// --------------------------------------------------

// PC register
reset_ff #(32) pcreg (
    clk,
    reset,
    PCNext,
    PC
);

// PC + 4
adder pcadd4 (
    PC,
    32'd4,
    PCPlus4
);

// Existing branch and JAL target: PC + ImmExt
adder pcaddbranch (
    PC,
    ImmExt,
    PCTarget
);

// JALR target:
// (rs1 + sign-extended immediate) & 0xFFFFFFFE

assign JalrTarget = ALUResult & 32'hFFFFFFFE;

// Select between normal branch/JAL target and JALR target
mux2 #(32) jalrtargetmux (
    PCTarget,
    JalrTarget,
    Jalr,
    PCJumpTarget
);

// Select next PC
mux2 #(32) pcmux (
    PCPlus4,
    PCJumpTarget,
    PCSrc,
    PCNext
);

// --------------------------------------------------
// Register file logic
// --------------------------------------------------

reg_file rf (
    clk,
    RegWrite,
    Instr[19:15],
    Instr[24:20],
    Instr[11:7],
    Result,
    SrcA,
    WriteData
);

// --------------------------------------------------
// Immediate generation
// --------------------------------------------------

imm_extend ext (
    Instr[31:7],
    ImmSrc,
    ImmExt
);

// --------------------------------------------------
// ALU operand selection
// --------------------------------------------------

// Normal instructions use register-file output.
// AUIPC uses current PC as ALU input A.

mux2 #(32) srcamux (
    SrcA,
    PC,
    ALUSrcA,
    SrcASelected
);

// Select register-file data or immediate for ALU input B
mux2 #(32) srcbmux (
    WriteData,
    ImmExt,
    ALUSrc,
    SrcB
);

// ALU
alu alu (
    SrcASelected,
    SrcB,
    ALUControl,
    ALUResult,
    Zero
);

// --------------------------------------------------
// Register write-back selection
// --------------------------------------------------

// 00 = ALUResult
// 01 = ReadData
// 10 = PCPlus4
// 11 = ImmExt (LUI)

mux4 #(32) resultmux (
    ALUResult,
    ReadData,
    PCPlus4,
    ImmExt,
    ResultSrc,
    Result
);

// --------------------------------------------------
// Data memory interface
// --------------------------------------------------

assign Mem_WrData = WriteData;
assign Mem_WrAddr = ALUResult;

endmodule