module hazard_unit (
    input [4:0] Rs1D,
    input [4:0] Rs2D,

    input [4:0] Rs1E,
    input [4:0] Rs2E,
    input [4:0] RdE,

    input [4:0] RdM,
    input RegWriteM,

    input [4:0] RdW,
    input RegWriteW,

    input [1:0] ResultSrcE,

    input PCSrcE,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,

    output StallF,
    output StallD,

    output FlushD,
    output FlushE
);

always @(*) begin

    // Default: use the normal register-file value
    ForwardAE = 2'b00;
    ForwardBE = 2'b00;

    // Forward operand A from MEM stage
    if (RegWriteM &&
        (RdM != 5'b00000) &&
        (RdM == Rs1E))

        ForwardAE = 2'b10;

    // Otherwise forward operand A from WB stage
    else if (RegWriteW &&
             (RdW != 5'b00000) &&
             (RdW == Rs1E))

        ForwardAE = 2'b01;


    // Forward operand B from MEM stage
    if (RegWriteM &&
        (RdM != 5'b00000) &&
        (RdM == Rs2E))

        ForwardBE = 2'b10;

    // Otherwise forward operand B from WB stage
    else if (RegWriteW &&
             (RdW != 5'b00000) &&
             (RdW == Rs2E))

        ForwardBE = 2'b01;

end


// ------------------------------------------------------------
// Load-use hazard
//
// ResultSrcE = 01 means the instruction in EX gets its result
// from memory. If the instruction currently in Decode needs
// that same register, one stall is required.
// ------------------------------------------------------------

wire load_use_hazard;

assign load_use_hazard =
        (ResultSrcE == 2'b01) &&
        (RdE != 5'b00000) &&
        (
            (RdE == Rs1D) ||
            (RdE == Rs2D)
        );


// Freeze PC and IF/ID during the load-use stall
assign StallF = load_use_hazard;
assign StallD = load_use_hazard;


// Flush wrong-path instructions after branch/jump
assign FlushD = PCSrcE;
assign FlushE = PCSrcE | load_use_hazard;

endmodule