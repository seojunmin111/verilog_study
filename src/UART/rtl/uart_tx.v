module uart_tx #(
    parameter DIV = 5
)(
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] data,
    output reg tx
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [1:0] state;
    reg [2:0] bit_cnt;
    reg [7:0] data_reg;
    wire tick;

    baud_gen #(.DIV(DIV)) u_baud (.clk(clk), .rst(rst | state == IDLE), .tick(tick));

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            bit_cnt <= 0;
            data_reg <= 0;
        end
        else begin
            case(state)
                IDLE: if(start) begin
                    data_reg <= data;
                    bit_cnt <= 0;
                    state <= START;
                end
                START: if(tick) 
                    state <= DATA;
                DATA: if(tick) begin
                    if (bit_cnt == 7)
                        state <= STOP;
                    else
                        bit_cnt <= bit_cnt + 1;
                end
                STOP: if(tick)
                    state <= IDLE;
            endcase
        end
    end

    always @(*) begin
        case (state)
            IDLE: tx = 1;
            START: tx = 0;
            DATA: tx = data_reg[bit_cnt];
            STOP: tx = 1;
            default: tx = 1;
        endcase
    end
endmodule