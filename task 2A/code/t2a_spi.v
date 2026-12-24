/*
eYRC26-27: Logic Quest
Task 2A: SPI Master Module
Description : Parameterizable SPI master controller supporting all 4 SPI
              modes (via CPOL/CPHA), configurable bit order (MSB/LSB
              first), and configurable word length. Derives SCLK by
              dividing down the 50MHz input clock (HALF_PERIOD sets the
              divide ratio). On `start`, shifts tx_data out on MOSI while
              simultaneously shifting MISO into rx_data; `busy` is high
              for the duration and `cs_out` is driven low for the transfer.
Parameters:
  CPOL             - Clock polarity (0: idle low, 1: idle high)        [default: 0]
  CPHA             - Clock phase (0: sample leading edge,
                      1: sample trailing edge)                        [default: 0]
  LSB_FIRST        - Bit order (0: MSB first, 1: LSB first)           [default: 0]
  SPI_WORD_LENGTH  - Number of bits per transfer                      [default: 8]
  HALF_PERIOD      - clk_50MHz cycles per SCLK half-period.
                      SCLK freq = 50MHz / (2 x HALF_PERIOD)           [default: 25 -> 1MHz]
Ports:
  clk_50MHz    (in )  1 bit               - System clock (50MHz)
  rst_n        (in )  1 bit               - Active-low async reset
  start        (in )  1 bit               - Pulse high (sampled in IDLE) to begin transfer
  tx_data      (in )  SPI_WORD_LENGTH     - Data word to transmit on MOSI
  miso_input   (in )  1 bit               - Serial data in from SPI slave
  sclk_out     (out)  1 bit               - SPI serial clock, idles at CPOL
  cs_out       (out)  1 bit               - Chip select, active-low during transfer
  mosi_output  (out)  1 bit               - Serial data out to SPI slave
  rx_data      (out)  SPI_WORD_LENGTH     - Data received from MISO (valid once busy=0)
  busy         (out)  1 bit               - High for the duration of an active transfer
*/

module t2a_spi
#(
    parameter CPOL             = 1'b0,
    parameter CPHA             = 1'b0,
    parameter LSB_FIRST        = 1'b0,
    parameter SPI_WORD_LENGTH  = 8,
    parameter HALF_PERIOD      = 25   // clk_50MHz cycles per half sclk period
)
(
    input wire clk_50MHz,
    input wire rst_n,

    input wire start,
    input wire [SPI_WORD_LENGTH-1:0] tx_data,
    input wire miso_input,

    output reg sclk_out,
    output reg cs_out,
    output reg mosi_output,

    output reg [SPI_WORD_LENGTH-1:0] rx_data,
    output reg busy
);

//////////////////DO NOT MAKE ANY CHANGES ABOVE THIS LINE //////////////////



/*
    SPI master control

    SCLK is generated from the 50 MHz system clock.
    The bit index is used instead of shifting the data registers,
    which keeps the transmit and receive positions easy to track.
*/

localparam integer COUNT_WIDTH =
    (HALF_PERIOD < 2) ? 1 : $clog2(HALF_PERIOD + 1);

localparam integer INDEX_WIDTH =
    (SPI_WORD_LENGTH < 2) ? 1 : $clog2(SPI_WORD_LENGTH);

reg [COUNT_WIDTH-1:0] half_count;
reg [INDEX_WIDTH-1:0] bit_index;

reg [SPI_WORD_LENGTH-1:0] tx_shift;
reg [SPI_WORD_LENGTH-1:0] rx_shift;

reg first_edge;


/*
    Put one received bit into the required position.
    This avoids changing the rest of the received word.
*/
function [SPI_WORD_LENGTH-1:0] put_rx_bit;
    input [SPI_WORD_LENGTH-1:0] current_data;
    input [INDEX_WIDTH-1:0] index;
    input serial_bit;

    begin
        put_rx_bit = current_data;
        put_rx_bit[index] = serial_bit;
    end
endfunction


always @(posedge clk_50MHz or negedge rst_n) begin

    if (!rst_n) begin
        half_count  <= 0;
        bit_index   <= 0;

        tx_shift    <= {SPI_WORD_LENGTH{1'b0}};
        rx_shift    <= {SPI_WORD_LENGTH{1'b0}};

        sclk_out    <= CPOL;
        cs_out      <= 1'b1;
        mosi_output <= 1'b0;
        rx_data     <= {SPI_WORD_LENGTH{1'b0}};
        busy        <= 1'b0;

        first_edge  <= 1'b0;
    end

    else begin

        /*
            No transfer is active.
            A new transfer is accepted only in this state.
        */
        if (!busy) begin

            sclk_out   <= CPOL;
            cs_out     <= 1'b1;
            half_count <= 0;
            first_edge <= 1'b0;

            if (start) begin

                busy   <= 1'b1;
                cs_out <= 1'b0;

                tx_shift <= tx_data;
                rx_shift <= {SPI_WORD_LENGTH{1'b0}};

                /*
                    For CPHA = 0, the first MOSI bit must be
                    available before the first rising/leading edge.
                */
                if (!CPHA) begin
                    if (LSB_FIRST)
                        mosi_output <= tx_data[0];
                    else
                        mosi_output <= tx_data[SPI_WORD_LENGTH-1];
                end
                else begin
                    mosi_output <= 1'b0;
                end

                /*
                    Select the first bit according to the
                    selected transmission order.
                */
                if (LSB_FIRST)
                    bit_index <= 0;
                else
                    bit_index <= SPI_WORD_LENGTH-1;

                /*
                    This flag handles the special first-edge timing.
                    The first edge occurs after HALF_PERIOD + 1
                    system-clock cycles.
                */
                half_count <= 0;
                first_edge <= 1'b1;
            end
        end

        else begin

            /*
                Generate the first SCLK edge.
            */
            if (first_edge) begin

                if (half_count == HALF_PERIOD) begin

                    half_count <= 0;
                    first_edge <= 1'b0;

                    /*
                        The clock starts at CPOL, so changing it here
                        creates the first leading edge.
                    */
                    sclk_out <= ~sclk_out;

                    if (CPHA) begin

                        /*
                            With CPHA = 1, MOSI changes on the
                            first leading edge.
                        */
                        if (LSB_FIRST)
                            mosi_output <= tx_shift[0];
                        else
                            mosi_output <= tx_shift[SPI_WORD_LENGTH-1];
                    end

                    else begin

                        /*
                            With CPHA = 0, MISO is sampled on
                            the first leading edge.
                        */
                        rx_shift <= put_rx_bit(
                            rx_shift,
                            bit_index,
                            miso_input
                        );
                    end
                end

                else begin
                    half_count <= half_count + 1'b1;
                end
            end

            else begin

                /*
                    All remaining SCLK transitions are separated
                    by exactly HALF_PERIOD system-clock cycles.
                */
                if (half_count == (HALF_PERIOD - 1)) begin

                    half_count <= 0;

                    /*
                        SCLK is at its idle level before a leading edge.
                    */
                    if (sclk_out == CPOL) begin

                        sclk_out <= ~sclk_out;

                        /*
                            CPHA = 1 changes MOSI on the leading edge.
                            CPHA = 0 samples MISO on the leading edge.
                        */
                        if (CPHA) begin

                            if (LSB_FIRST)
                                mosi_output <= tx_shift[bit_index];
                            else
                                mosi_output <= tx_shift[bit_index];
                        end

                        else begin

                            rx_shift <= put_rx_bit(
                                rx_shift,
                                bit_index,
                                miso_input
                            );
                        end
                    end

                    else begin

                        /*
                            This is the trailing edge.
                            SCLK returns to the idle level here.
                        */
                        sclk_out <= CPOL;

                        if (CPHA) begin

                            /*
                                CPHA = 1 samples MISO on the
                                trailing edge.
                            */
                            if (bit_index == (
                                LSB_FIRST ?
                                SPI_WORD_LENGTH-1 : 0
                            )) begin

                                /*
                                    Include the final sampled bit
                                    directly in rx_data.
                                */
                                rx_data <= put_rx_bit(
                                    rx_shift,
                                    bit_index,
                                    miso_input
                                );

                                rx_shift <= put_rx_bit(
                                    rx_shift,
                                    bit_index,
                                    miso_input
                                );

                                busy        <= 1'b0;
                                cs_out      <= 1'b1;
                                mosi_output <= 1'b0;
                                half_count  <= 0;
                            end

                            else begin

                                rx_shift <= put_rx_bit(
                                    rx_shift,
                                    bit_index,
                                    miso_input
                                );

                                if (LSB_FIRST)
                                    bit_index <= bit_index + 1'b1;
                                else
                                    bit_index <= bit_index - 1'b1;
                            end
                        end

                        else begin

                            /*
                                CPHA = 0 has already sampled MISO
                                on the preceding leading edge.

                                The trailing edge is therefore used
                                to prepare the next MOSI bit.
                            */
                            if (bit_index == (
                                LSB_FIRST ?
                                SPI_WORD_LENGTH-1 : 0
                            )) begin

                                /*
                                    All bits have now been received.
                                */
                                rx_data <= rx_shift;

                                busy        <= 1'b0;
                                cs_out      <= 1'b1;
                                mosi_output <= 1'b0;
                                half_count  <= 0;
                            end

                            else begin

                                if (LSB_FIRST) begin
                                    bit_index   <= bit_index + 1'b1;
                                    mosi_output <= tx_shift[bit_index + 1'b1];
                                end
                                else begin
                                    bit_index   <= bit_index - 1'b1;
                                    mosi_output <= tx_shift[bit_index - 1'b1];
                                end
                            end
                        end
                    end
                end

                else begin
                    half_count <= half_count + 1'b1;
                end
            end
        end
    end
end



//////////////////DO NOT MAKE ANY CHANGES BELOW THIS LINE //////////////////

endmodule
