// t1_riscv_cpu.v - top module for Task 1C

module t1_riscv_cpu (
    input clk, reset,

    input        Ext_MemWrite,
    input [31:0] Ext_WriteData,
    input [31:0] Ext_DataAdr,

    output        MemWrite,
    output [31:0] WriteData,
    output [31:0] DataAdr,
    output [31:0] ReadData,

    output [31:0] PC,
    output [31:0] Result
);

wire [31:0] Instr;

wire [31:0] DataAdr_rv32;
wire [31:0] WriteData_rv32;
wire [31:0] WriteData_internal_rv32;

wire MemWrite_rv32;


// --------------------------------------------------------
// CPU
// --------------------------------------------------------

riscv_cpu rvcpu (
    clk,
    reset,

    PC,
    Instr,

    MemWrite_rv32,
    DataAdr_rv32,
    WriteData_rv32,
    WriteData_internal_rv32,

    ReadData,

    Result
);


// --------------------------------------------------------
// Instruction memory
// --------------------------------------------------------

instr_mem instrmem (
    PC,
    Instr
);


// --------------------------------------------------------
// Data memory
//
// During reset, external testbench writes are used.
//
// During normal operation, the internal RMW value is used
// for SB/SH and normal WriteData for SW.
// --------------------------------------------------------

data_mem datamem (
    clk,
    MemWrite,
    DataAdr,

    reset ?
        (Ext_MemWrite ?
            Ext_WriteData :
            WriteData_internal_rv32) :
        WriteData_internal_rv32,

    ReadData
);


// --------------------------------------------------------
// External interface
// --------------------------------------------------------

assign MemWrite =
    (Ext_MemWrite && reset) ?
    1'b1 :
    MemWrite_rv32;


// IMPORTANT:
// Keep this as the original register value.
// The testbench checks SB/SH WriteData directly.

assign WriteData =
    (Ext_MemWrite && reset) ?
    Ext_WriteData :
    WriteData_rv32;


assign DataAdr =
    reset ?
    Ext_DataAdr :
    DataAdr_rv32;

endmodule
