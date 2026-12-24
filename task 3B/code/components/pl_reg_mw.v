module pl_reg_mw (
    input clk,
    input en,
    input clr,

    input [31:0] ALUResultM,
    input [31:0] ReadDataM,
    input [31:0] WriteDataM,
    input [31:0] PCPlus4M,
    input [31:0] SpecialResultM,

    input [4:0] RdM,

    input RegWriteM,
    input [1:0] ResultSrcM,

    output reg [31:0] ALUResultW,
    output reg [31:0] ReadDataW,
    output reg [31:0] WriteDataW,
    output reg [31:0] PCPlus4W,
    output reg [31:0] SpecialResultW,

    output reg [4:0] RdW,

    output reg RegWriteW,
    output reg [1:0] ResultSrcW
);

always @(posedge clk) begin

    if (clr) begin

        ALUResultW     <= 32'b0;
        ReadDataW      <= 32'b0;
        WriteDataW     <= 32'b0;
        PCPlus4W       <= 32'b0;
        SpecialResultW <= 32'b0;

        RdW            <= 5'b0;

        RegWriteW      <= 1'b0;
        ResultSrcW     <= 2'b00;

    end
    else if (en) begin

        ALUResultW     <= ALUResultM;
        ReadDataW      <= ReadDataM;
        WriteDataW     <= WriteDataM;
        PCPlus4W       <= PCPlus4M;
        SpecialResultW <= SpecialResultM;

        RdW            <= RdM;

        RegWriteW      <= RegWriteM;
        ResultSrcW     <= ResultSrcM;

    end

end

endmodule