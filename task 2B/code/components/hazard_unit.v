// hazard_unit.v
//
// Forwarding:
// 00 = original register-file value
// 01 = result from MEM/WB
// 10 = result from EX/MEM
//
// Load-use hazard:
// stall Fetch and Decode
// flush Execute
//
// Taken branch/jump:
// flush Decode and Execute

module hazard_unit (

    input [4:0] Rs1D,
    input [4:0] Rs2D,

    input [4:0] Rs1E,
    input [4:0] Rs2E,
    input [4:0] RdE,

    input [4:0] RdM,
    input       RegWriteM,

    input [4:0] RdW,
    input       RegWriteW,

    input [1:0] ResultSrcE,

    input       PCSrcE,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,

    output StallF,
    output StallD,

    output FlushD,
    output FlushE

);

    wire load_use_hazard;


    // ------------------------------------------------------------
    // Forward A
    // ------------------------------------------------------------

    always @(*) begin

        ForwardAE = 2'b00;
        ForwardBE = 2'b00;


        if (RegWriteM &&
            (RdM != 5'b00000) &&
            (RdM == Rs1E)) begin

            ForwardAE = 2'b10;

        end
        else if (RegWriteW &&
                 (RdW != 5'b00000) &&
                 (RdW == Rs1E)) begin

            ForwardAE = 2'b01;

        end


        // --------------------------------------------------------
        // Forward B
        // --------------------------------------------------------

        if (RegWriteM &&
            (RdM != 5'b00000) &&
            (RdM == Rs2E)) begin

            ForwardBE = 2'b10;

        end
        else if (RegWriteW &&
                 (RdW != 5'b00000) &&
                 (RdW == Rs2E)) begin

            ForwardBE = 2'b01;

        end

    end


    // ------------------------------------------------------------
    // Load-use hazard
    // ResultSrcE[0] = 1 for load
    // ------------------------------------------------------------

    assign load_use_hazard =

        ResultSrcE[0] &&
        (RdE != 5'b00000) &&
        ((RdE == Rs1D) || (RdE == Rs2D));


    // Stall Fetch
    assign StallF = load_use_hazard;


    // Stall Decode
    assign StallD = load_use_hazard;


    // Taken branch/jump flushes Decode
    assign FlushD = PCSrcE;


    // Flush Execute for:
    // 1. taken branch/jump
    // 2. load-use hazard
    assign FlushE = PCSrcE | load_use_hazard;

endmodule