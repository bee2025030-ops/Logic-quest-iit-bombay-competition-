// data_mem.v
//
// Resource-optimized data memory.
//
// Logical size:
//     64 words x 32 bits = 256 bytes
//
// Supports:
//     LB
//     LH
//     LW
//     LBU
//     LHU
//     SB
//     SH
//     SW
//
// The memory is organized as 64 x 32-bit words so Quartus can
// map it efficiently into Cyclone IV M9K memory.
//
// The read address is captured on the falling edge.
// The memory output is then available during the second half
// of the cycle and is captured into MEM/WB on the next rising edge.
//
// Verilog-2001 compatible

module data_mem #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_SIZE   = 64
)(
    input                     clk,
    input                     wr_en,

    input      [2:0]          funct3,

    input      [ADDR_WIDTH-1:0] wr_addr,
    input      [ADDR_WIDTH-1:0] wr_data,

    output reg [DATA_WIDTH-1:0] rd_data_mem
);


    // ============================================================
    // MEMORY
    // ============================================================

    // 64 x 32 = 2048 bits = same 256-byte data memory
    (* ramstyle = "M9K" *)
    reg [DATA_WIDTH-1:0] data_ram [0:MEM_SIZE-1];


    // ============================================================
    // REGISTERED READ ADDRESS
    // ============================================================

    reg [5:0] rd_word_addr;
    reg [1:0] rd_byte_off;
    reg [2:0] rd_funct3;


    // ============================================================
    // INITIAL VALUES
    // ============================================================

    initial begin

        rd_word_addr = 6'b0;
        rd_byte_off  = 2'b0;
        rd_funct3    = 3'b010;

    end


    // ============================================================
    // WRITE PORT
    // ============================================================

    always @(posedge clk) begin

        if (wr_en) begin

            case (funct3)

                // ------------------------------------------------
                // SB
                // ------------------------------------------------

                3'b000: begin

                    case (wr_addr[1:0])

                        2'b00:
                            data_ram[wr_addr[7:2]][7:0]
                                <= wr_data[7:0];

                        2'b01:
                            data_ram[wr_addr[7:2]][15:8]
                                <= wr_data[7:0];

                        2'b10:
                            data_ram[wr_addr[7:2]][23:16]
                                <= wr_data[7:0];

                        2'b11:
                            data_ram[wr_addr[7:2]][31:24]
                                <= wr_data[7:0];

                    endcase

                end


                // ------------------------------------------------
                // SH
                //
                // Normal aligned halfword stores use offsets
                // 00 and 10.
                // ------------------------------------------------

                3'b001: begin

                    case (wr_addr[1:0])

                        2'b00:
                            data_ram[wr_addr[7:2]][15:0]
                                <= wr_data[15:0];

                        2'b10:
                            data_ram[wr_addr[7:2]][31:16]
                                <= wr_data[15:0];

                        default: begin
                        end

                    endcase

                end


                // ------------------------------------------------
                // SW
                //
                // Word stores are word-aligned.
                // ------------------------------------------------

                3'b010: begin

                    if (wr_addr[1:0] == 2'b00)
                        data_ram[wr_addr[7:2]]
                            <= wr_data;

                end


                default: begin
                end

            endcase

        end

    end


    // ============================================================
    // READ ADDRESS REGISTER
    // ============================================================

    always @(negedge clk) begin

        rd_word_addr <= wr_addr[7:2];
        rd_byte_off  <= wr_addr[1:0];
        rd_funct3    <= funct3;

    end


    // ============================================================
    // CURRENT WORD
    // ============================================================

    wire [31:0] rd_word;

    assign rd_word =
        data_ram[rd_word_addr];


    // ============================================================
    // READ PORT
    // ============================================================

    always @(*) begin

        rd_data_mem = 32'b0;


        case (rd_funct3)

            // ----------------------------------------------------
            // LB
            // ----------------------------------------------------

            3'b000: begin

                case (rd_byte_off)

                    2'b00:
                        rd_data_mem =
                            {{24{rd_word[7]}}, rd_word[7:0]};

                    2'b01:
                        rd_data_mem =
                            {{24{rd_word[15]}}, rd_word[15:8]};

                    2'b10:
                        rd_data_mem =
                            {{24{rd_word[23]}}, rd_word[23:16]};

                    2'b11:
                        rd_data_mem =
                            {{24{rd_word[31]}}, rd_word[31:24]};

                endcase

            end


            // ----------------------------------------------------
            // LH
            //
            // Required aligned halfword locations:
            // offset 0 and offset 2
            // ----------------------------------------------------

            3'b001: begin

                case (rd_byte_off)

                    2'b00:
                        rd_data_mem =
                            {{16{rd_word[15]}},
                             rd_word[15:0]};

                    2'b10:
                        rd_data_mem =
                            {{16{rd_word[31]}},
                             rd_word[31:16]};

                    default:
                        rd_data_mem = 32'b0;

                endcase

            end


            // ----------------------------------------------------
            // LW
            // ----------------------------------------------------

            3'b010: begin

                if (rd_byte_off == 2'b00)
                    rd_data_mem = rd_word;

                else
                    rd_data_mem = 32'b0;

            end


            // ----------------------------------------------------
            // LBU
            // ----------------------------------------------------

            3'b100: begin

                case (rd_byte_off)

                    2'b00:
                        rd_data_mem =
                            {24'b0, rd_word[7:0]};

                    2'b01:
                        rd_data_mem =
                            {24'b0, rd_word[15:8]};

                    2'b10:
                        rd_data_mem =
                            {24'b0, rd_word[23:16]};

                    2'b11:
                        rd_data_mem =
                            {24'b0, rd_word[31:24]};

                endcase

            end


            // ----------------------------------------------------
            // LHU
            // ----------------------------------------------------

            3'b101: begin

                case (rd_byte_off)

                    2'b00:
                        rd_data_mem =
                            {16'b0, rd_word[15:0]};

                    2'b10:
                        rd_data_mem =
                            {16'b0, rd_word[31:16]};

                    default:
                        rd_data_mem = 32'b0;

                endcase

            end


            default:
                rd_data_mem = 32'b0;

        endcase

    end

endmodule