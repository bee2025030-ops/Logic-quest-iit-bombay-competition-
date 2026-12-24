module pl_reg_em (
    input clk,
    input en,
    input clr,

    input [31:0] ALUResultE,
    input [31:0] WriteDataE,
    input [31:0] PCPlus4E,
    input [31:0] SpecialResultE,

    input [4:0] RdE,
    input [2:0] funct3E,

    input RegWriteE,
    input [1:0] ResultSrcE,
    input MemWriteE,

    output reg [31:0] ALUResultM,
    output reg [31:0] WriteDataM,
    output reg [31:0] PCPlus4M,
    output reg [31:0] SpecialResultM,

    output reg [4:0] RdM,
    output reg [2:0] funct3M,

    output reg RegWriteM,
    output reg [1:0] ResultSrcM,
    output reg MemWriteM
);

always @(posedge clk) begin

    if (clr) begin

        ALUResultM     <= 32'b0;
        WriteDataM     <= 32'b0;
        PCPlus4M       <= 32'b0;
        SpecialResultM <= 32'b0;

        RdM            <= 5'b0;
        funct3M        <= 3'b0;

        RegWriteM      <= 1'b0;
        ResultSrcM     <= 2'b00;
        MemWriteM      <= 1'b0;

    end
    else if (en) begin

        ALUResultM     <= ALUResultE;
        WriteDataM     <= WriteDataE;
        PCPlus4M       <= PCPlus4E;
        SpecialResultM <= SpecialResultE;

        RdM            <= RdE;
        funct3M        <= funct3E;

        RegWriteM      <= RegWriteE;
        ResultSrcM     <= ResultSrcE;
        MemWriteM      <= MemWriteE;

    end

end

endmodule