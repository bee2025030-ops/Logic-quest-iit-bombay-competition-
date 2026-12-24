// pl_reg_de.v
// ID/EX pipeline register

module pl_reg_de (
    input clk,
    input en,
    input clr,

    input [31:0] RD1D,
    input [31:0] RD2D,
    input [31:0] ImmExtD,
    input [31:0] PCD,
    input [31:0] PCPlus4D,

    input [4:0] Rs1D,
    input [4:0] Rs2D,
    input [4:0] RdD,

    input [2:0] funct3D,

    input RegWriteD,
    input [1:0] ResultSrcD,
    input MemWriteD,
    input JumpD,
    input BranchD,
    input JalrD,
    input ALUSrcD,
    input [3:0] ALUControlD,

    input LuiD,

    output reg [31:0] RD1E,
    output reg [31:0] RD2E,
    output reg [31:0] ImmExtE,
    output reg [31:0] PCE,
    output reg [31:0] PCPlus4E,

    output reg [4:0] Rs1E,
    output reg [4:0] Rs2E,
    output reg [4:0] RdE,

    output reg [2:0] funct3E,

    output reg RegWriteE,
    output reg [1:0] ResultSrcE,
    output reg MemWriteE,
    output reg JumpE,
    output reg BranchE,
    output reg JalrE,
    output reg ALUSrcE,
    output reg [3:0] ALUControlE,

    output reg LuiE
);

always @(posedge clk) begin

    if (clr) begin

        RD1E        <= 32'b0;
        RD2E        <= 32'b0;
        ImmExtE     <= 32'b0;
        PCE         <= 32'b0;
        PCPlus4E    <= 32'b0;

        Rs1E        <= 5'b0;
        Rs2E        <= 5'b0;
        RdE         <= 5'b0;

        funct3E     <= 3'b0;

        RegWriteE   <= 1'b0;
        ResultSrcE  <= 2'b00;
        MemWriteE   <= 1'b0;
        JumpE       <= 1'b0;
        BranchE     <= 1'b0;
        JalrE       <= 1'b0;
        ALUSrcE     <= 1'b0;
        ALUControlE <= 4'b0000;

        LuiE        <= 1'b0;

    end
    else if (en) begin

        RD1E        <= RD1D;
        RD2E        <= RD2D;
        ImmExtE     <= ImmExtD;
        PCE         <= PCD;
        PCPlus4E    <= PCPlus4D;

        Rs1E        <= Rs1D;
        Rs2E        <= Rs2D;
        RdE         <= RdD;

        funct3E     <= funct3D;

        RegWriteE   <= RegWriteD;
        ResultSrcE  <= ResultSrcD;
        MemWriteE   <= MemWriteD;
        JumpE       <= JumpD;
        BranchE     <= BranchD;
        JalrE       <= JalrD;
        ALUSrcE     <= ALUSrcD;
        ALUControlE <= ALUControlD;

        LuiE        <= LuiD;

    end

end

endmodule