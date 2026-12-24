// reg_file.v
// Resource-optimized 32 x 32-bit register file
//
// Two read ports are implemented as two identical RAM copies.
// Read addresses are captured on the falling edge.
// Write also occurs on the falling edge.
//
// The duplicated memories allow Quartus to infer simple
// dual-port M9K memories instead of building large mux
// networks from Logic Elements.
//
// Register x0 is permanently zero.
//
// Verilog-2001 compatible

module reg_file #(parameter DATA_WIDTH = 32) (

    input clk,
    input wr_en,

    input [4:0] rd_addr1,
    input [4:0] rd_addr2,
    input [4:0] wr_addr,

    input [DATA_WIDTH-1:0] wr_data,

    output [DATA_WIDTH-1:0] rd_data1,
    output [DATA_WIDTH-1:0] rd_data2

);

    // ------------------------------------------------------------
    // Two RAM copies.
    //
    // RAM A -> read port 1
    // RAM B -> read port 2
    //
    // Logical register-file contents remain exactly 32 x 32.
    // ------------------------------------------------------------

    (* ramstyle = "M9K" *)
    reg [DATA_WIDTH-1:0] reg_file_a [0:31];

    (* ramstyle = "M9K" *)
    reg [DATA_WIDTH-1:0] reg_file_b [0:31];


    // ------------------------------------------------------------
    // Registered read addresses.
    //
    // Decode values are stable during the cycle.
    // At the falling edge the addresses are captured.
    // The RAM outputs are then available during the following
    // half-cycle and are captured by the ID/EX registers at the
    // next rising edge.
    // ------------------------------------------------------------

    reg [4:0] rd_addr1_q;
    reg [4:0] rd_addr2_q;


    // ------------------------------------------------------------
    // Initial state
    // ------------------------------------------------------------

    initial begin

        reg_file_a[0] = 32'b0;
        reg_file_b[0] = 32'b0;

        rd_addr1_q = 5'b00000;
        rd_addr2_q = 5'b00000;

    end


    // ------------------------------------------------------------
    // WRITE + READ ADDRESS REGISTER
    // ------------------------------------------------------------

    always @(negedge clk) begin

        // Capture decode read addresses
        rd_addr1_q <= rd_addr1;
        rd_addr2_q <= rd_addr2;


        // Write both RAM copies
        if (wr_en && (wr_addr != 5'b00000)) begin

            reg_file_a[wr_addr] <= wr_data;
            reg_file_b[wr_addr] <= wr_data;

        end

    end


    // ------------------------------------------------------------
    // RAM outputs
    // ------------------------------------------------------------

    wire [DATA_WIDTH-1:0] ram_data1;
    wire [DATA_WIDTH-1:0] ram_data2;

    assign ram_data1 =
        reg_file_a[rd_addr1_q];

    assign ram_data2 =
        reg_file_b[rd_addr2_q];


    // ------------------------------------------------------------
    // Read ports
    //
    // The write-through condition guarantees that if the register
    // being read is simultaneously being written back, the newest
    // value is seen by Decode.
    // ------------------------------------------------------------

    assign rd_data1 =
        (rd_addr1_q == 5'b00000) ?
        {DATA_WIDTH{1'b0}} :

        ((wr_en &&
          (wr_addr == rd_addr1_q) &&
          (wr_addr != 5'b00000)) ?
          wr_data :
          ram_data1);


    assign rd_data2 =
        (rd_addr2_q == 5'b00000) ?
        {DATA_WIDTH{1'b0}} :

        ((wr_en &&
          (wr_addr == rd_addr2_q) &&
          (wr_addr != 5'b00000)) ?
          wr_data :
          ram_data2);

endmodule