module uart_rx #(
    parameter DIV = 10
)(
    input wire clk,
    input wire rst,
    input wire rx,
    output reg [7:0] data,
    output reg valid
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [1:0] state;
    reg [15:0] cnt;
    reg [2:0] bit_cnt;
    reg [7:0] data_reg;

    always @(posedge clk) begin
        if (rst) begin 
            state <= IDLE;
            cnt <= 0;
            bit_cnt <= 0;
            data_reg <= 0;
            data <= 0;
            valid <= 0;

        end
        else begin
            valid <= 0;
            case(state)
                IDLE: if(rx == 0) begin 
                    cnt <= 0;
                    state <= START;
                end
                START: if (cnt == DIV/2 - 1) begin
                    cnt <= 0;
                    if (rx == 0)
                        state <= DATA;
                    else
                        state <= IDLE;
                end 
                    else
                        cnt <= cnt + 1;
                DATA: if (cnt == DIV - 1) begin
                    cnt <= 0;
                    data_reg[bit_cnt] <= rx;
                    if (bit_cnt == 7) begin
                        bit_cnt <= 0;
                        state   <= STOP;
                    end 
                        else
                            bit_cnt <= bit_cnt + 1;
                end 
                    else
                        cnt <= cnt + 1;
                STOP: if (cnt == DIV - 1) begin
                    cnt <= 0;
                    if (rx == 1) begin
                        data  <= data_reg;
                        valid <= 1;
                    end
                    state <= IDLE;
                end 
                    else
                        cnt <= cnt + 1;
            endcase
        end
    end
endmodule