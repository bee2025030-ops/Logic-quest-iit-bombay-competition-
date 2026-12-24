module datapath (
    input         clk,
    input         reset,

    output [1:0]  ResultSrc,
    output        ALUSrc,
    output        RegWrite,
    output [1:0]  ImmSrc,
    output [3:0]  ALUControl,
    output        Branch,
    output        Jump,
    output        Jalr,

    output [31:0] PC,
    input  [31:0] Instr,

    output        MemWrite,
    output [31:0] Mem_WrAddr,
    output [31:0] Mem_WrData,
    input  [31:0] ReadData,

    output [31:0] Result,
    output [2:0]  funct3,
    output [31:0] PCW,
    output [31:0] ALUResultW,
    output [31:0] WriteDataW,
    output [31:0] Mem_RdAddr
);

    // Fetch
    wire [31:0] PCF, PCNextF, PCPlus4F;
    wire StallF, StallD, FlushD, FlushE;

    adder pc_plus4 (
        .a(PCF),
        .b(32'd4),
        .sum(PCPlus4F)
    );

    reset_ff #(32) pc_reg (
        .clk(clk),
        .rst(reset),
        .clr(StallF),
        .d(PCNextF),
        .q(PCF)
    );

    assign PC = PCF;

    wire [31:0] InstrD, PCD, PCPlus4D;

    pl_reg_fd if_id (
        .clk(clk),
        .en(~StallD),
        .clr(reset | FlushD),
        .InstrF(Instr),
        .PCF(PCF),
        .PCPlus4F(PCPlus4F),
        .InstrD(InstrD),
        .PCD(PCD),
        .PCPlus4D(PCPlus4D)
    );

    // Decode
    wire [1:0] ResultSrcD, ImmSrcD;
    wire [3:0] ALUControlD;
    wire ALUSrcD, RegWriteD, BranchD, JumpD, JalrD, MemWriteD;
    wire [2:0] funct3D;
    wire funct7b5D;

    assign funct3D   = InstrD[14:12];
    assign funct7b5D = InstrD[30];

    controller decode_controller (
        .op(InstrD[6:0]),
        .funct3(InstrD[14:12]),
        .funct7b5(InstrD[30]),
        .ResultSrc(ResultSrcD),
        .MemWrite(MemWriteD),
        .ALUSrc(ALUSrcD),
        .RegWrite(RegWriteD),
        .Branch(BranchD),
        .Jump(JumpD),
        .Jalr(JalrD),
        .ImmSrc(ImmSrcD),
        .ALUControl(ALUControlD)
    );

    assign ResultSrc  = ResultSrcD;
    assign ALUSrc     = ALUSrcD;
    assign RegWrite   = RegWriteD;
    assign ImmSrc     = ImmSrcD;
    assign ALUControl = ALUControlD;
    assign Branch     = BranchD;
    assign Jump       = JumpD;
    assign Jalr       = JalrD;

    wire [4:0] Rs1D, Rs2D, RdD;
    wire [31:0] RD1D, RD2D;
    wire [4:0] RdW;
    wire RegWriteW;
    wire [31:0] ResultW;

    assign Rs1D = InstrD[19:15];
    assign Rs2D = InstrD[24:20];
    assign RdD  = InstrD[11:7];

    reg_file registers (
        .clk(clk),
        .wr_en(RegWriteW),
        .rd_addr1(Rs1D),
        .rd_addr2(Rs2D),
        .wr_addr(RdW),
        .wr_data(ResultW),
        .rd_data1(RD1D),
        .rd_data2(RD2D)
    );

    wire [31:0] ImmExtD_raw, UImmD, ImmExtD;
    wire LuiD;

    assign UImmD = {InstrD[31:12], 12'b0};

    imm_extend extend (
        .instr(InstrD[31:7]),
        .immsrc(ImmSrcD),
        .immext(ImmExtD_raw)
    );

    assign ImmExtD = ((InstrD[6:0] == 7'b0110111) ||
                     (InstrD[6:0] == 7'b0010111)) ? UImmD : ImmExtD_raw;
    assign LuiD = (InstrD[6:0] == 7'b0110111);

    // ID/EX pipeline register
    wire [31:0] RD1E, RD2E, ImmExtE, PCE, PCPlus4E;
    wire [4:0] Rs1E, Rs2E, RdE;
    wire [2:0] funct3E;
    wire [1:0] ResultSrcE;
    wire [3:0] ALUControlE;
    wire RegWriteE, MemWriteE, JumpE, BranchE, JalrE, ALUSrcE, LuiE;

    pl_reg_de id_ex (
        .clk(clk),
        .en(1'b1),
        .clr(reset | FlushE),

        .RD1D(RD1D),
        .RD2D(RD2D),
        .ImmExtD(ImmExtD),
        .PCD(PCD),
        .PCPlus4D(PCPlus4D),
        .Rs1D(Rs1D),
        .Rs2D(Rs2D),
        .RdD(RdD),
        .funct3D(funct3D),
        .RegWriteD(RegWriteD),
        .ResultSrcD(ResultSrcD),
        .MemWriteD(MemWriteD),
        .JumpD(JumpD),
        .BranchD(BranchD),
        .JalrD(JalrD),
        .ALUSrcD(ALUSrcD),
        .ALUControlD(ALUControlD),
        .LuiD(LuiD),

        .RD1E(RD1E),
        .RD2E(RD2E),
        .ImmExtE(ImmExtE),
        .PCE(PCE),
        .PCPlus4E(PCPlus4E),
        .Rs1E(Rs1E),
        .Rs2E(Rs2E),
        .RdE(RdE),
        .funct3E(funct3E),
        .RegWriteE(RegWriteE),
        .ResultSrcE(ResultSrcE),
        .MemWriteE(MemWriteE),
        .JumpE(JumpE),
        .BranchE(BranchE),
        .JalrE(JalrE),
        .ALUSrcE(ALUSrcE),
        .ALUControlE(ALUControlE),
        .LuiE(LuiE)
    );

    wire [31:0] ALUResultM, WriteDataM, PCPlus4M, SpecialResultM;
    wire [4:0] RdM;
    wire [2:0] funct3M;
    wire [1:0] ResultSrcM;
    wire RegWriteM, MemWriteM;
    wire [1:0] ForwardAE, ForwardBE;
    wire PCSrcE;

    hazard_unit hazards (
        .Rs1D(Rs1D),
        .Rs2D(Rs2D),
        .Rs1E(Rs1E),
        .Rs2E(Rs2E),
        .RdE(RdE),
        .RdM(RdM),
        .RegWriteM(RegWriteM),
        .RdW(RdW),
        .RegWriteW(RegWriteW),
        .ResultSrcE(ResultSrcE),
        .PCSrcE(PCSrcE),
        .ForwardAE(ForwardAE),
        .ForwardBE(ForwardBE),
        .StallF(StallF),
        .StallD(StallD),
        .FlushD(FlushD),
        .FlushE(FlushE)
    );

    // Execute and forwarding
    wire [31:0] SrcAE, SrcBEReg, SrcBE;
    wire [31:0] ResultM;

    assign SrcAE = (ForwardAE == 2'b10) ? ResultM :
                   (ForwardAE == 2'b01) ? ResultW : RD1E;

    assign SrcBEReg = (ForwardBE == 2'b10) ? ResultM :
                      (ForwardBE == 2'b01) ? ResultW : RD2E;

    assign SrcBE = ALUSrcE ? ImmExtE : SrcBEReg;

    wire [31:0] ALUResultE;
    wire ZeroE;

    alu alu_core (
        .a(SrcAE),
        .b(SrcBE),
        .alu_ctrl(ALUControlE),
        .alu_out(ALUResultE),
        .zero(ZeroE)
    );

    reg BranchConditionE;

    always @(*) begin
        case (funct3E)
            3'b000: BranchConditionE = (SrcAE == SrcBEReg);
            3'b001: BranchConditionE = (SrcAE != SrcBEReg);
            3'b100: BranchConditionE = ($signed(SrcAE) < $signed(SrcBEReg));
            3'b101: BranchConditionE = ($signed(SrcAE) >= $signed(SrcBEReg));
            3'b110: BranchConditionE = (SrcAE < SrcBEReg);
            3'b111: BranchConditionE = (SrcAE >= SrcBEReg);
            default: BranchConditionE = 1'b0;
        endcase
    end

    wire [31:0] BranchTargetE, JalrTargetE, SpecialResultE;

    assign BranchTargetE = PCE + ImmExtE;
    assign JalrTargetE = {ALUResultE[31:1], 1'b0};
    assign PCSrcE = JalrE | JumpE | (BranchE & BranchConditionE);
    assign SpecialResultE = LuiE ? ImmExtE : (PCE + ImmExtE);

    assign PCNextF = JalrE ? JalrTargetE :
                     (JumpE || (BranchE && BranchConditionE))
                     ? BranchTargetE : PCPlus4F;

    // EX/MEM pipeline register
    pl_reg_em ex_mem (
        .clk(clk),
        .en(1'b1),
        .clr(reset),

        .ALUResultE(ALUResultE),
        .WriteDataE(SrcBEReg),
        .PCPlus4E(PCPlus4E),
        .SpecialResultE(SpecialResultE),
        .RdE(RdE),
        .funct3E(funct3E),
        .RegWriteE(RegWriteE),
        .ResultSrcE(ResultSrcE),
        .MemWriteE(MemWriteE),

        .ALUResultM(ALUResultM),
        .WriteDataM(WriteDataM),
        .PCPlus4M(PCPlus4M),
        .SpecialResultM(SpecialResultM),
        .RdM(RdM),
        .funct3M(funct3M),
        .RegWriteM(RegWriteM),
        .ResultSrcM(ResultSrcM),
        .MemWriteM(MemWriteM)
    );

    assign MemWrite   = MemWriteM;
    assign Mem_WrAddr = ALUResultM;
    assign Mem_WrData = WriteDataM;
    assign Mem_RdAddr = ALUResultE;
    assign funct3     = funct3M;

    assign ResultM = (ResultSrcM == 2'b00) ? ALUResultM :
                     (ResultSrcM == 2'b01) ? ReadData :
                     (ResultSrcM == 2'b10) ? PCPlus4M :
                                             SpecialResultM;

    // MEM/WB pipeline register
    wire [31:0] ALUResultW_internal, ReadDataW, WriteDataW_internal;
    wire [31:0] PCPlus4W, SpecialResultW;
    wire [1:0] ResultSrcW;

    pl_reg_mw mem_wb (
        .clk(clk),
        .en(1'b1),
        .clr(reset),

        .ALUResultM(ALUResultM),
        .ReadDataM(ReadData),
        .WriteDataM(WriteDataM),
        .PCPlus4M(PCPlus4M),
        .SpecialResultM(SpecialResultM),
        .RdM(RdM),
        .RegWriteM(RegWriteM),
        .ResultSrcM(ResultSrcM),

        .ALUResultW(ALUResultW_internal),
        .ReadDataW(ReadDataW),
        .WriteDataW(WriteDataW_internal),
        .PCPlus4W(PCPlus4W),
        .SpecialResultW(SpecialResultW),
        .RdW(RdW),
        .RegWriteW(RegWriteW),
        .ResultSrcW(ResultSrcW)
    );

    assign ResultW = (ResultSrcW == 2'b00) ? ALUResultW_internal :
                     (ResultSrcW == 2'b01) ? ReadDataW :
                     (ResultSrcW == 2'b10) ? PCPlus4W :
                                             SpecialResultW;

    assign Result     = ResultW;
    assign ALUResultW = ALUResultW_internal;
    assign WriteDataW = WriteDataW_internal;
    assign PCW        = PCPlus4W - 32'd4;

endmodule