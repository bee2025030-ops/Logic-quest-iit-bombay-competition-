// riscv_cpu.v - single-cycle RISC-V CPU processor

module riscv_cpu (
    input         clk,
    input         reset,

    output [31:0] PC,
    input  [31:0] Instr,

    output        MemWrite,
    output [31:0] Mem_WrAddr,
    output [31:0] Mem_WrData,
    output [31:0] Mem_WrData_Internal,

    input  [31:0] ReadData,

    output [31:0] Result
);


// --------------------------------------------------------
// Control signals
// --------------------------------------------------------

wire        ALUSrc;
wire        ALUSrcA;
wire        RegWrite;
wire        Jump;
wire        Jalr;

wire        Zero;
wire        Less;
wire        LessU;

wire        PCSrc;

wire [1:0]  ResultSrc;
wire [2:0]  ImmSrc;
wire [3:0]  ALUControl;


// --------------------------------------------------------
// Controller
// --------------------------------------------------------

controller c (
    Instr[6:0],
    Instr[14:12],
    Instr[30],

    Zero,
    Less,
    LessU,

    ResultSrc,
    MemWrite,
    PCSrc,
    ALUSrc,
    ALUSrcA,
    RegWrite,
    Jump,
    Jalr,
    ImmSrc,
    ALUControl
);


// --------------------------------------------------------
// Datapath
// --------------------------------------------------------

datapath dp (
    clk,
    reset,

    ResultSrc,
    PCSrc,
    ALUSrc,
    ALUSrcA,
    RegWrite,
    ImmSrc,
    ALUControl,
    Jalr,

    Zero,
    Less,
    LessU,

    PC,
    Instr,

    Mem_WrAddr,
    Mem_WrData,
    Mem_WrData_Internal,

    ReadData,

    Result
);

endmodule