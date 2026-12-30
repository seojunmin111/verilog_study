module spi_master #(
    parameter HALF_DIV = 5
)(
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [7:0] tx_data,
    output wire [7:0] rx_data,
    output wire done,
    output wire sclk,
    output wire cs_n,
    output wire mosi,
    input wire miso
);
    localparam IDLE = 2'd0, TRANSFER = 2'd1, DONE = 2'd2;

    reg [1:0] state;
    reg [7:0] tx_shift;
    reg [7:0] rx_shift;
    reg [2:0] bit_cnt;
    wire rise_tick;
    wire fall_tick;

    wire en = (state == TRANSFER);

    sclk_gen #(.HALF_DIV(HALF_DIV)) u_sclk(.clk(clk), .rst_n(rst_n), .en(en), .sclk(sclk),
                                           .rise_tick(rise_tick), .fall_tick(fall_tick));
    assign cs_n = !(state == TRANSFER);
    assign done = (state == DONE);
    assign rx_data = rx_shift;
    assign mosi = tx_shift[7];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            tx_shift <= 0;
            rx_shift <= 0;
            bit_cnt <= 0;
        end
        else begin
            case (state)
                IDLE: if (start) begin
                    tx_shift <= tx_data;
                    bit_cnt <= 0;
                    state <= TRANSFER;
                end

                TRANSFER: begin
                    if (rise_tick)
                        rx_shift <= {rx_shift[6:0], miso};
                    if (fall_tick) begin
                        if(bit_cnt == 7)
                            state <= DONE;
                        else begin 
                            tx_shift <= {tx_shift[6:0], 1'b0};
                            bit_cnt <= bit_cnt + 1;
                        end
                    end
                end

                DONE: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
