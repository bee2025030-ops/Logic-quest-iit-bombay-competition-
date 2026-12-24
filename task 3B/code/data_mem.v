module data_mem #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_SIZE   = 128
)(
    input                       clk,
    input                       wr_en,
    input      [2:0]            funct3,
    input      [ADDR_WIDTH-1:0] wr_addr,
    input      [DATA_WIDTH-1:0] wr_data,
    output reg [DATA_WIDTH-1:0] rd_data_mem,
    input      [ADDR_WIDTH-1:0] rd_addr
);

    // EX supplies the read address one clock before the load reaches MEM.
    wire [6:0] write_word_addr = wr_addr[8:2];
    wire [6:0] read_word_addr  = rd_addr[8:2];

    wire store_byte = (funct3 == 3'b000);
    wire store_half = (funct3 == 3'b001) && !wr_addr[0];
    wire store_word = (funct3 == 3'b010);

    reg [3:0] lane_mask;

    always @(*) begin
        lane_mask = 4'b0000;

        if (store_word)
            lane_mask = 4'b1111;
        else if (store_half)
            lane_mask = wr_addr[1] ? 4'b1100 : 4'b0011;
        else if (store_byte)
            lane_mask = 4'b0001 << wr_addr[1:0];
    end

    wire [3:0] lane_write_en = {4{wr_en}} & lane_mask;

    wire [31:0] lane_write_data;
    assign lane_write_data[7:0]   = wr_data[7:0];
    assign lane_write_data[15:8]  = store_byte
                                  ? wr_data[7:0] : wr_data[15:8];
    assign lane_write_data[23:16] = store_word
                                  ? wr_data[23:16] : wr_data[7:0];
    assign lane_write_data[31:24] = store_word ? wr_data[31:24] :
                                   store_half ? wr_data[15:8] :
                                                wr_data[7:0];

    wire same_word = (write_word_addr == read_word_addr);
    wire [31:0] read_word;

    genvar lane;
    generate
        for (lane = 0; lane < 4; lane = lane + 1) begin : byte_bank
            (* ramstyle = "M9K, no_rw_check" *)
            reg [7:0] memory [0:MEM_SIZE-1];

            reg [7:0] ram_read_data;
            reg [7:0] forwarded_data;
            reg       forward_lane;

            wire [7:0] write_byte = lane_write_data[8*lane +: 8];

            always @(posedge clk) begin
                if (lane_write_en[lane])
                    memory[write_word_addr] <= write_byte;

                ram_read_data <= memory[read_word_addr];
            end

            // Forward a same-address store only on the lanes it writes.
            always @(posedge clk) begin
                forward_lane   <= same_word && lane_write_en[lane];
                forwarded_data <= write_byte;
            end

            assign read_word[8*lane +: 8] = forward_lane
                                             ? forwarded_data
                                             : ram_read_data;
        end
    endgenerate

    // The Task 3B testbench reads uut.datamem.data_ram directly.
    // synthesis translate_off
    wire [31:0] data_ram [0:MEM_SIZE-1];

    genvar word_index;
    generate
        for (word_index = 0; word_index < MEM_SIZE;
             word_index = word_index + 1) begin : testbench_ram_view
            assign data_ram[word_index] = {
                byte_bank[3].memory[word_index],
                byte_bank[2].memory[word_index],
                byte_bank[1].memory[word_index],
                byte_bank[0].memory[word_index]
            };
        end
    endgenerate
    // synthesis translate_on

    reg [7:0] selected_byte;
    wire [15:0] selected_half = wr_addr[1]
                              ? read_word[31:16] : read_word[15:0];

    always @(*) begin
        // In MEM, wr_addr also supplies the current load's byte offset.
        case (wr_addr[1:0])
            2'b00: selected_byte = read_word[7:0];
            2'b01: selected_byte = read_word[15:8];
            2'b10: selected_byte = read_word[23:16];
            2'b11: selected_byte = read_word[31:24];
            default: selected_byte = 8'bx;
        endcase

        case (funct3)
            3'b000: rd_data_mem = {{24{selected_byte[7]}}, selected_byte}; // LB
            3'b001: rd_data_mem = wr_addr[0] ? 32'b0 :
                                 {{16{selected_half[15]}}, selected_half}; // LH
            3'b010: rd_data_mem = read_word;                               // LW
            3'b100: rd_data_mem = {24'b0, selected_byte};                   // LBU
            3'b101: rd_data_mem = wr_addr[0] ? 32'b0 :
                                 {16'b0, selected_half};                   // LHU
            default: rd_data_mem = 32'b0;
        endcase
    end

endmodule