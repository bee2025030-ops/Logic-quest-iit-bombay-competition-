// datapath.v
// 5-stage pipelined RV32I datapath
//
// Fetch -> Decode -> Execute -> Memory -> Writeback
//
// Includes:
//     IF/ID
//     ID/EX
//     EX/MEM
//     MEM/WB
//     Forwarding
//     Load-use stall
//     Branch/jump flush
//     LUI
//     AUIPC
//
// Resource-optimized version
// Verilog-2001 compatible

module datapath (

    input         clk,
    input         reset,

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
    output [31:0] WriteDataW

);


    // ============================================================
    // FETCH STAGE
    // ============================================================

    reg [31:0] PC_reg;

    wire [31:0] PCPlus4F;
    wire [31:0] PCNextF;

    assign PC = PC_reg;

    assign PCPlus4F =
        PC_reg + 32'd4;


    // ============================================================
    // IF / ID PIPELINE REGISTER
    // ============================================================

    reg [31:0] InstrD;
    reg [31:0] PCD;
    reg [31:0] PCPlus4D;


    // ============================================================
    // DECODE STAGE
    // ============================================================

    wire [4:0] Rs1D;
    wire [4:0] Rs2D;
    wire [4:0] RdD;

    assign Rs1D = InstrD[19:15];
    assign Rs2D = InstrD[24:20];
    assign RdD  = InstrD[11:7];


    // ------------------------------------------------------------
    // Decode control signals
    // ------------------------------------------------------------

    wire [1:0] ResultSrcD;

    wire MemWriteD;
    wire ALUSrcD;
    wire RegWriteD;

    wire BranchD;
    wire JumpD;
    wire JalrD;

    wire [1:0] ImmSrcD;

    wire [3:0] ALUControlD;


    // ------------------------------------------------------------
    // Register file outputs
    // ------------------------------------------------------------

    wire [31:0] RD1D;
    wire [31:0] RD2D;


    // ------------------------------------------------------------
    // Immediate
    // ------------------------------------------------------------

    wire [31:0] ImmExtD;

    // U-type immediate
    // Used by LUI and AUIPC
    wire [31:0] UImmD;

    assign UImmD =
        {InstrD[31:12], 12'b0};


    // ============================================================
    // ID / EX PIPELINE REGISTERS
    // ============================================================

    reg [31:0] RD1E;
    reg [31:0] RD2E;
    reg [31:0] ImmExtE;

    // Separate U-type immediate pipeline register
    reg [31:0] UImmE;

    reg [31:0] PCE;
    reg [31:0] PCPlus4E;

    reg [4:0] Rs1E;
    reg [4:0] Rs2E;
    reg [4:0] RdE;

    reg [2:0] Funct3E;
    reg [6:0] OpcodeE;

    reg [1:0] ResultSrcE;

    reg MemWriteE;
    reg ALUSrcE;
    reg RegWriteE;

    reg BranchE;
    reg JumpE;
    reg JalrE;

    reg [3:0] ALUControlE;


    // ============================================================
    // EX / MEM PIPELINE REGISTERS
    // ============================================================

    reg [31:0] ALUResultM;
    reg [31:0] WriteDataM;
    reg [31:0] PCPlus4M;

    reg [4:0] RdM;

    reg [2:0] Funct3M;

    reg [1:0] ResultSrcM;

    reg MemWriteM;
    reg RegWriteM;


    // ============================================================
    // MEM / WB PIPELINE REGISTERS
    // ============================================================

    reg [31:0] ALUResultW_reg;
    reg [31:0] ReadDataW;
    reg [31:0] PCPlus4W;

    reg [31:0] WriteDataW_reg;

    reg [4:0] RdW;

    reg [1:0] ResultSrcW;

    reg RegWriteW;


    // ============================================================
    // HAZARD SIGNALS
    // ============================================================

    wire [1:0] ForwardAE;
    wire [1:0] ForwardBE;

    wire StallF;
    wire StallD;

    wire FlushD;
    wire FlushE;

    wire PCSrcE;


    // ============================================================
    // WRITEBACK RESULT
    // ============================================================

    wire [31:0] ResultW;


    // ============================================================
    // CONTROLLER
    // ============================================================

    controller ctrlD (

        .op         (InstrD[6:0]),
        .funct3     (InstrD[14:12]),
        .funct7b5   (InstrD[30]),

        .ResultSrc  (ResultSrcD),

        .MemWrite   (MemWriteD),
        .ALUSrc     (ALUSrcD),

        .RegWrite   (RegWriteD),

        .Branch     (BranchD),
        .Jump       (JumpD),
        .Jalr       (JalrD),

        .ImmSrc     (ImmSrcD),

        .ALUControl (ALUControlD)

    );


    // ============================================================
    // IMMEDIATE EXTENSION
    // ============================================================

    imm_extend extD (

        .instr  (InstrD[31:7]),
        .immsrc (ImmSrcD),
        .immext (ImmExtD)

    );


    // ============================================================
    // REGISTER FILE
    // ============================================================

    reg_file rf (

        .clk      (clk),

        .wr_en    (RegWriteW),

        .rd_addr1 (Rs1D),
        .rd_addr2 (Rs2D),

        .wr_addr  (RdW),

        .wr_data  (ResultW),

        .rd_data1 (RD1D),
        .rd_data2 (RD2D)

    );


    // ============================================================
    // HAZARD UNIT
    // ============================================================

    hazard_unit hu (

        .Rs1D       (Rs1D),
        .Rs2D       (Rs2D),

        .Rs1E       (Rs1E),
        .Rs2E       (Rs2E),
        .RdE        (RdE),

        .RdM        (RdM),
        .RegWriteM  (RegWriteM),

        .RdW        (RdW),
        .RegWriteW  (RegWriteW),

        .ResultSrcE (ResultSrcE),

        .PCSrcE     (PCSrcE),

        .ForwardAE  (ForwardAE),
        .ForwardBE  (ForwardBE),

        .StallF     (StallF),
        .StallD     (StallD),

        .FlushD     (FlushD),
        .FlushE     (FlushE)

    );


    // ============================================================
    // FORWARDING
    // ============================================================

    reg [31:0] ForwardedA;
    reg [31:0] ForwardedB;


    always @(*) begin

        // --------------------------------------------------------
        // Forward A
        // --------------------------------------------------------

        case (ForwardAE)

            2'b00:
                ForwardedA = RD1E;

            2'b01:
                ForwardedA = ResultW;

            2'b10:
                ForwardedA = ALUResultM;

            default:
                ForwardedA = RD1E;

        endcase


        // --------------------------------------------------------
        // Forward B
        // --------------------------------------------------------

        case (ForwardBE)

            2'b00:
                ForwardedB = RD2E;

            2'b01:
                ForwardedB = ResultW;

            2'b10:
                ForwardedB = ALUResultM;

            default:
                ForwardedB = RD2E;

        endcase

    end


    // ============================================================
    // ALU INPUT B
    // ============================================================

    wire [31:0] ALUInputB;

    assign ALUInputB =
        ALUSrcE ?
        ImmExtE :
        ForwardedB;


    // ============================================================
    // ALU
    // ============================================================

    wire [31:0] ALUCoreResultE;
    wire        ZeroE;


    alu aluE (

        .a        (ForwardedA),
        .b        (ALUInputB),

        .alu_ctrl (ALUControlE),

        .alu_out  (ALUCoreResultE),
        .zero     (ZeroE)

    );


    // ============================================================
    // BRANCH CONDITION
    //
    // IMPORTANT RESOURCE OPTIMIZATION
    //
    // Instead of creating separate 32-bit comparators here:
    //
    //     ==, !=, <, >=
    //
    // use the existing ALU comparison result.
    //
    // ALUControl for branches is selected in alu_decoder:
    //
    //     BEQ/BNE -> SUB
    //     BLT/BGE -> SLT
    //     BLTU/BGEU -> SLTU
    //
    // Therefore:
    //
    //     BEQ  -> ZeroE
    //     BNE  -> !ZeroE
    //     BLT  -> ALUCoreResultE[0]
    //     BGE  -> !ALUCoreResultE[0]
    //     BLTU -> ALUCoreResultE[0]
    //     BGEU -> !ALUCoreResultE[0]
    //
    // ============================================================

    reg TakeBranchE;

    always @(*) begin

        TakeBranchE = 1'b0;

        case (Funct3E)

            // BEQ
            3'b000:
                TakeBranchE = ZeroE;


            // BNE
            3'b001:
                TakeBranchE = ~ZeroE;


            // BLT
            3'b100:
                TakeBranchE = ALUCoreResultE[0];


            // BGE
            3'b101:
                TakeBranchE = ~ALUCoreResultE[0];


            // BLTU
            3'b110:
                TakeBranchE = ALUCoreResultE[0];


            // BGEU
            3'b111:
                TakeBranchE = ~ALUCoreResultE[0];


            default:
                TakeBranchE = 1'b0;

        endcase

    end


    // ============================================================
    // BRANCH / AUIPC TARGET ADDER
    //
    // IMPORTANT RESOURCE OPTIMIZATION
    //
    // AUIPC needs:
    //
    //     PCE + UImmE
    //
    // Branch/JAL need:
    //
    //     PCE + ImmExtE
    //
    // Reuse one adder for both instead of having a separate
    // AUIPC adder.
    //
    // ============================================================

    wire [31:0] TargetImmE;
    wire [31:0] BranchTargetE;

    assign TargetImmE =
        (OpcodeE == 7'b0010111) ?
        UImmE :
        ImmExtE;

    assign BranchTargetE =
        PCE + TargetImmE;


    // ============================================================
    // JALR TARGET
    //
    // IMPORTANT RESOURCE OPTIMIZATION
    //
    // JALR already uses:
    //
    //     ALUSrcE = 1
    //     ALUControlE = ADD
    //
    // so ALUCoreResultE is already:
    //
    //     ForwardedA + ImmExtE
    //
    // No separate 32-bit adder is required.
    //
    // ============================================================

    wire [31:0] JalrTargetE;

    assign JalrTargetE =
        ALUCoreResultE &
        32'hFFFFFFFE;


    // ============================================================
    // PC SOURCE
    // ============================================================

    assign PCSrcE =
        JumpE |
        JalrE |
        (BranchE & TakeBranchE);


    // ============================================================
    // NEXT PC
    // ============================================================

    assign PCNextF =

        JalrE ?
        JalrTargetE :

        PCSrcE ?
        BranchTargetE :

        PCPlus4F;


    // ============================================================
    // EXECUTE RESULT
    // ============================================================

    reg [31:0] ALUResultE;


    always @(*) begin

        case (OpcodeE)

            // ----------------------------------------------------
            // LUI
            // ----------------------------------------------------

            7'b0110111:

                ALUResultE =
                    UImmE;


            // ----------------------------------------------------
            // AUIPC
            //
            // Reuses BranchTargetE adder.
            // ----------------------------------------------------

            7'b0010111:

                ALUResultE =
                    BranchTargetE;


            // ----------------------------------------------------
            // Normal ALU operation
            // ----------------------------------------------------

            default:

                ALUResultE =
                    ALUCoreResultE;

        endcase

    end


    // ============================================================
    // MEMORY INTERFACE
    // ============================================================

    assign MemWrite =
        MemWriteM;

    assign Mem_WrAddr =
        ALUResultM;

    assign Mem_WrData =
        WriteDataM;

    assign funct3 =
        Funct3M;


    // ============================================================
    // WRITEBACK MUX
    // ============================================================

    mux3 #(32) result_mux (

        .d0  (ALUResultW_reg),
        .d1  (ReadDataW),
        .d2  (PCPlus4W),

        .sel (ResultSrcW),

        .y   (ResultW)

    );


    assign Result =
        ResultW;


    // ============================================================
    // DEBUG OUTPUTS
    // ============================================================

    assign ALUResultW =
        ALUResultW_reg;

    assign WriteDataW =
        WriteDataW_reg;


    // PC of instruction currently in WB

    assign PCW =
        PCPlus4W - 32'd4;


    // ============================================================
    // INITIAL VALUES
    // ============================================================

    initial begin

        // --------------------------------------------------------
        // FETCH
        // --------------------------------------------------------

        PC_reg = 32'b0;


        // --------------------------------------------------------
        // IF / ID
        // --------------------------------------------------------

        InstrD   = 32'b0;
        PCD      = 32'b0;
        PCPlus4D = 32'b0;


        // --------------------------------------------------------
        // ID / EX
        // --------------------------------------------------------

        RD1E = 32'b0;
        RD2E = 32'b0;

        ImmExtE = 32'b0;
        UImmE   = 32'b0;

        PCE      = 32'b0;
        PCPlus4E = 32'b0;

        Rs1E = 5'b0;
        Rs2E = 5'b0;
        RdE  = 5'b0;

        Funct3E = 3'b0;
        OpcodeE = 7'b0;

        ResultSrcE = 2'b00;

        MemWriteE = 1'b0;
        ALUSrcE   = 1'b0;
        RegWriteE = 1'b0;

        BranchE = 1'b0;
        JumpE   = 1'b0;
        JalrE   = 1'b0;

        ALUControlE = 4'b0000;


        // --------------------------------------------------------
        // EX / MEM
        // --------------------------------------------------------

        ALUResultM = 32'b0;
        WriteDataM = 32'b0;
        PCPlus4M   = 32'b0;

        RdM = 5'b0;
        Funct3M = 3'b0;

        ResultSrcM = 2'b00;

        MemWriteM = 1'b0;
        RegWriteM = 1'b0;


        // --------------------------------------------------------
        // MEM / WB
        // --------------------------------------------------------

        ALUResultW_reg = 32'b0;
        ReadDataW      = 32'b0;
        PCPlus4W       = 32'b0;

        WriteDataW_reg = 32'b0;

        RdW = 5'b0;

        ResultSrcW = 2'b00;

        RegWriteW = 1'b0;

    end


    // ============================================================
    // PIPELINE STATE UPDATE
    // ============================================================

    always @(posedge clk) begin

        // ========================================================
        // RESET
        // ========================================================

        if (reset) begin

            // ----------------------------------------------------
            // FETCH
            // ----------------------------------------------------

            PC_reg <= 32'b0;


            // ----------------------------------------------------
            // IF / ID
            // ----------------------------------------------------

            InstrD   <= 32'b0;
            PCD      <= 32'b0;
            PCPlus4D <= 32'b0;


            // ----------------------------------------------------
            // ID / EX
            // ----------------------------------------------------

            RD1E <= 32'b0;
            RD2E <= 32'b0;

            ImmExtE <= 32'b0;
            UImmE   <= 32'b0;

            PCE      <= 32'b0;
            PCPlus4E <= 32'b0;

            Rs1E <= 5'b0;
            Rs2E <= 5'b0;
            RdE  <= 5'b0;

            Funct3E <= 3'b0;
            OpcodeE <= 7'b0;

            ResultSrcE <= 2'b00;

            MemWriteE <= 1'b0;
            ALUSrcE   <= 1'b0;
            RegWriteE <= 1'b0;

            BranchE = 1'b0;
            JumpE   = 1'b0;
            JalrE   = 1'b0;

            ALUControlE <= 4'b0000;


            // ----------------------------------------------------
            // EX / MEM
            // ----------------------------------------------------

            ALUResultM <= 32'b0;
            WriteDataM <= 32'b0;
            PCPlus4M   <= 32'b0;

            RdM <= 5'b0;

            Funct3M <= 3'b0;

            ResultSrcM <= 2'b00;

            MemWriteM <= 1'b0;
            RegWriteM <= 1'b0;


            // ----------------------------------------------------
            // MEM / WB
            // ----------------------------------------------------

            ALUResultW_reg <= 32'b0;
            ReadDataW      <= 32'b0;
            PCPlus4W       <= 32'b0;

            WriteDataW_reg <= 32'b0;

            RdW <= 5'b0;

            ResultSrcW <= 2'b00;

            RegWriteW <= 1'b0;

        end


        // ========================================================
        // NORMAL OPERATION
        // ========================================================

        else begin

            // ----------------------------------------------------
            // FETCH
            // ----------------------------------------------------

            if (!StallF)
                PC_reg <= PCNextF;


            // ----------------------------------------------------
            // IF -> ID
            // ----------------------------------------------------

            if (FlushD) begin

                InstrD   <= 32'b0;
                PCD      <= 32'b0;
                PCPlus4D <= 32'b0;

            end

            else if (!StallD) begin

                InstrD   <= Instr;
                PCD      <= PC_reg;
                PCPlus4D <= PCPlus4F;

            end


            // ----------------------------------------------------
            // ID -> EX
            // ----------------------------------------------------

            if (FlushE) begin

                RD1E <= 32'b0;
                RD2E <= 32'b0;

                ImmExtE <= 32'b0;
                UImmE   <= 32'b0;

                PCE      <= 32'b0;
                PCPlus4E <= 32'b0;

                Rs1E <= 5'b0;
                Rs2E <= 5'b0;
                RdE  <= 5'b0;

                Funct3E <= 3'b0;
                OpcodeE <= 7'b0;

                ResultSrcE <= 2'b00;

                MemWriteE <= 1'b0;
                ALUSrcE   <= 1'b0;
                RegWriteE <= 1'b0;

                BranchE <= 1'b0;
                JumpE   <= 1'b0;
                JalrE   <= 1'b0;

                ALUControlE <= 4'b0000;

            end

            else begin

                RD1E <= RD1D;
                RD2E <= RD2D;

                // Normal immediate
                ImmExtE <= ImmExtD;

                // U-type immediate
                UImmE <= UImmD;

                PCE      <= PCD;
                PCPlus4E <= PCPlus4D;

                Rs1E <= Rs1D;
                Rs2E <= Rs2D;
                RdE  <= RdD;

                Funct3E <= InstrD[14:12];
                OpcodeE <= InstrD[6:0];

                ResultSrcE <= ResultSrcD;

                MemWriteE <= MemWriteD;
                ALUSrcE   <= ALUSrcD;
                RegWriteE <= RegWriteD;

                BranchE <= BranchD;
                JumpE   <= JumpD;
                JalrE   <= JalrD;

                ALUControlE <= ALUControlD;

            end


            // ----------------------------------------------------
            // EX -> MEM
            // ----------------------------------------------------

            ALUResultM <=
                ALUResultE;

            // Store data uses forwarded B value
            WriteDataM <=
                ForwardedB;

            PCPlus4M <=
                PCPlus4E;

            RdM <=
                RdE;

            Funct3M <=
                Funct3E;

            ResultSrcM <=
                ResultSrcE;

            MemWriteM <=
                MemWriteE;

            RegWriteM <=
                RegWriteE;


            // ----------------------------------------------------
            // MEM -> WB
            // ----------------------------------------------------

            ALUResultW_reg <=
                ALUResultM;

            ReadDataW <=
                ReadData;

            PCPlus4W <=
                PCPlus4M;

            WriteDataW_reg <=
                WriteDataM;

            RdW <=
                RdM;

            ResultSrcW <=
                ResultSrcM;

            RegWriteW <=
                RegWriteM;

        end

    end

endmodule