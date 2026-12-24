// instr_mem.v
//
// Resource-optimized instruction ROM.
//
// Logical size:
//     512 words x 32 bits
//
// Read address is captured on the falling clock edge.
// ROM output is unregistered, so the instruction is available
// before the following rising edge.
//
// Cyclone IV M9K is used for the actual ROM storage.
//
// Verilog-2001 compatible

module instr_mem #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_SIZE   = 512
)(
    input                  clk,
    input  [ADDR_WIDTH-1:0] instr_addr,
    output [DATA_WIDTH-1:0] instr
);


    // ------------------------------------------------------------
    // Instruction ROM
    //
    // 512 x 32 = same instruction memory as before.
    // ------------------------------------------------------------

    (* ramstyle = "M9K" *)
    reg [DATA_WIDTH-1:0] instr_ram [0:MEM_SIZE-1];


    // ------------------------------------------------------------
    // Registered instruction address
    // ------------------------------------------------------------

    reg [8:0] instr_addr_q;


    initial begin

        instr_addr_q = 9'b0;

        $readmemh("rv32i_test.hex", instr_ram);

    end


    // ------------------------------------------------------------
    // Read address capture
    // ------------------------------------------------------------

    always @(negedge clk) begin

        instr_addr_q <=
            instr_addr[10:2];

    end


    // ------------------------------------------------------------
    // ROM output
    // ------------------------------------------------------------

    assign instr =
        instr_ram[instr_addr_q];

endmodule