// pl_riscv_cpu.v

module pl_riscv_cpu (

    input         clk,
    input         reset,

    input         Ext_MemWrite,
    input  [31:0] Ext_WriteData,
    input  [31:0] Ext_DataAdr,

    output        MemWrite,

    output [31:0] WriteData,
    output [31:0] DataAdr,
    output [31:0] ReadData,

    output [31:0] PCW,
    output [31:0] Result,
    output [31:0] ALUResultW,
    output [31:0] WriteDataW

);

    wire [31:0] Instr;
    wire [31:0] PC;

    wire [31:0] DataAdr_rv32;
    wire [31:0] WriteData_rv32;

    wire [2:0] Store;
    wire [2:0] funct3;

    wire MemWrite_rv32;


    // ============================================================
    // CPU
    // ============================================================

    riscv_cpu rvcpu (

        .clk         (clk),
        .reset       (reset),

        .PC          (PC),
        .Instr       (Instr),

        .MemWrite    (MemWrite_rv32),

        .Mem_WrAddr  (DataAdr_rv32),
        .Mem_WrData  (WriteData_rv32),

        .ReadData    (ReadData),

        .Result      (Result),
        .funct3      (funct3),

        .PCW         (PCW),
        .ALUResultW  (ALUResultW),
        .WriteDataW  (WriteDataW)

    );


    // ============================================================
    // INSTRUCTION MEMORY
    // ============================================================

    instr_mem instrmem (

        .clk        (clk),
        .instr_addr (PC),
        .instr      (Instr)

    );


    // ============================================================
    // DATA MEMORY
    // ============================================================

    data_mem datamem (

        .clk      (clk),
        .wr_en    (MemWrite),

        .funct3   (Store),

        .wr_addr  (DataAdr),
        .wr_data  (WriteData),

        .rd_data_mem (ReadData)

    );


    // ============================================================
    // EXTERNAL MEMORY WRITE
    //
    // Used by the testbench while reset is asserted.
    // ============================================================

    assign Store =

        (Ext_MemWrite && reset) ?
        3'b010 :
        funct3;


    assign MemWrite =

        (Ext_MemWrite && reset) ?
        1'b1 :
        MemWrite_rv32;


    assign WriteData =

        (Ext_MemWrite && reset) ?
        Ext_WriteData :
        WriteData_rv32;


    assign DataAdr =

        reset ?
        Ext_DataAdr :
        DataAdr_rv32;

endmodule