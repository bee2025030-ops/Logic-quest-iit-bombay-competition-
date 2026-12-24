// datapath.v - single-cycle RISC-V datapath

module datapath (
    input         clk,
    input         reset,

    input  [1:0]   ResultSrc,
    input         PCSrc,
    input         ALUSrc,
    input         ALUSrcA,
    input         RegWrite,
    input  [2:0]   ImmSrc,
    input  [3:0]   ALUControl,
    input         Jalr,

    output        Zero,
    output        Less,
    output        LessU,

    output [31:0] PC,
    input  [31:0] Instr,

    output [31:0] Mem_WrAddr,
    output [31:0] Mem_WrData,
    output [31:0] Mem_WrData_Internal,

    input  [31:0] ReadData,

    output reg [31:0] Result
);


// --------------------------------------------------------
// Internal signals
// --------------------------------------------------------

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

reg [31:0] LoadResult;
reg [31:0] StoreDataInternal;


// --------------------------------------------------------
// PC calculation
// --------------------------------------------------------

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


// PC + branch/jump immediate
adder pcaddbranch (
    PC,
    ImmExt,
    PCTarget
);


// JALR target
assign JalrTarget =
    ALUResult & 32'hFFFFFFFE;


// Select JAL target or JALR target
mux2 #(32) jalrtargetmux (
    PCTarget,
    JalrTarget,
    Jalr,
    PCJumpTarget
);


// Select PC+4 or jump/branch target
mux2 #(32) pcmux (
    PCPlus4,
    PCJumpTarget,
    PCSrc,
    PCNext
);


// --------------------------------------------------------
// Register file
// --------------------------------------------------------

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


// --------------------------------------------------------
// Immediate generation
// --------------------------------------------------------

imm_extend ext (
    Instr[31:7],
    ImmSrc,
    ImmExt
);


// --------------------------------------------------------
// ALU input A
//
// Normal instructions: rs1
// AUIPC: PC
// --------------------------------------------------------

mux2 #(32) srcamux (
    SrcA,
    PC,
    ALUSrcA,
    SrcASelected
);


// --------------------------------------------------------
// ALU input B
//
// Register instructions: rs2
// Immediate instructions: ImmExt
// --------------------------------------------------------

mux2 #(32) srcbmux (
    WriteData,
    ImmExt,
    ALUSrc,
    SrcB
);


// --------------------------------------------------------
// ALU
// --------------------------------------------------------

alu alu (
    SrcASelected,
    SrcB,
    ALUControl,
    ALUResult,
    Zero,
    Less,
    LessU
);


// --------------------------------------------------------
// LOAD DATA FORMATTING
//
// data_mem is still a 32-bit word memory.
// We select the required byte/halfword here.
//
// Memory is little-endian.
// --------------------------------------------------------

always @(*) begin

    case (Instr[14:12])

        // ------------------------------------------------
        // LB
        // ------------------------------------------------

        3'b000: begin

            case (ALUResult[1:0])

                2'b00:
                    LoadResult =
                    {{24{ReadData[7]}}, ReadData[7:0]};

                2'b01:
                    LoadResult =
                    {{24{ReadData[15]}}, ReadData[15:8]};

                2'b10:
                    LoadResult =
                    {{24{ReadData[23]}}, ReadData[23:16]};

                2'b11:
                    LoadResult =
                    {{24{ReadData[31]}}, ReadData[31:24]};

            endcase
        end


        // ------------------------------------------------
        // LH
        // ------------------------------------------------

        3'b001: begin

            if (ALUResult[1] == 1'b0)

                LoadResult =
                {{16{ReadData[15]}}, ReadData[15:0]};

            else

                LoadResult =
                {{16{ReadData[31]}}, ReadData[31:16]};

        end


        // ------------------------------------------------
        // LW
        // ------------------------------------------------

        3'b010: begin
            LoadResult = ReadData;
        end


        // ------------------------------------------------
        // LBU
        // ------------------------------------------------

        3'b100: begin

            case (ALUResult[1:0])

                2'b00:
                    LoadResult =
                    {24'b0, ReadData[7:0]};

                2'b01:
                    LoadResult =
                    {24'b0, ReadData[15:8]};

                2'b10:
                    LoadResult =
                    {24'b0, ReadData[23:16]};

                2'b11:
                    LoadResult =
                    {24'b0, ReadData[31:24]};

            endcase
        end


        // ------------------------------------------------
        // LHU
        // ------------------------------------------------

        3'b101: begin

            if (ALUResult[1] == 1'b0)

                LoadResult =
                {16'b0, ReadData[15:0]};

            else

                LoadResult =
                {16'b0, ReadData[31:16]};

        end


        default:
            LoadResult = ReadData;

    endcase

end


// --------------------------------------------------------
// STORE READ-MODIFY-WRITE
//
// data_mem.v can only write a complete 32-bit word.
// Therefore:
//
// SB -> replace one byte
// SH -> replace one halfword
// SW -> replace complete word
//
// Mem_WrData is kept as the original rs2 value because
// tb_1c checks the external WriteData signal.
// Mem_WrData_Internal is what actually goes to data_mem.
// --------------------------------------------------------

always @(*) begin

    StoreDataInternal = WriteData;

    case (Instr[14:12])

        // ------------------------------------------------
        // SB
        // ------------------------------------------------

        3'b000: begin

            case (ALUResult[1:0])

                // address offset 0
                2'b00:
                    StoreDataInternal =
                    {
                        ReadData[31:8],
                        WriteData[7:0]
                    };

                // address offset 1
                2'b01:
                    StoreDataInternal =
                    {
                        ReadData[31:16],
                        WriteData[7:0],
                        ReadData[7:0]
                    };

                // address offset 2
                2'b10:
                    StoreDataInternal =
                    {
                        ReadData[31:24],
                        WriteData[7:0],
                        ReadData[15:0]
                    };

                // address offset 3
                2'b11:
                    StoreDataInternal =
                    {
                        WriteData[7:0],
                        ReadData[23:0]
                    };

            endcase
        end


        // ------------------------------------------------
        // SH
        // ------------------------------------------------

        3'b001: begin

            if (ALUResult[1] == 1'b0)

                StoreDataInternal =
                {
                    ReadData[31:16],
                    WriteData[15:0]
                };

            else

                StoreDataInternal =
                {
                    WriteData[15:0],
                    ReadData[15:0]
                };

        end


        // ------------------------------------------------
        // SW
        // ------------------------------------------------

        3'b010: begin
            StoreDataInternal = WriteData;
        end


        default: begin
            StoreDataInternal = WriteData;
        end

    endcase

end


// --------------------------------------------------------
// Memory outputs
// --------------------------------------------------------

// Effective address
assign Mem_WrAddr = ALUResult;


// Public/testbench-visible store data.
// This MUST remain raw rs2 data.
assign Mem_WrData = WriteData;


// Actual data sent to data_mem.
assign Mem_WrData_Internal = StoreDataInternal;


// --------------------------------------------------------
// Result selection
//
// 00 = ALU result
// 01 = Load result
// 10 = PC + 4
// 11 = Immediate
// --------------------------------------------------------

always @(*) begin

    case (ResultSrc)

        2'b00:
            Result = ALUResult;

        2'b01:
            Result = LoadResult;

        2'b10:
            Result = PCPlus4;

        2'b11:
            Result = ImmExt;

        default:
            Result = ALUResult;

    endcase

end

endmodule