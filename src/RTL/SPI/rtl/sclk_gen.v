module sclk_gen #(
    parameter HALF_DIV = 5
)(
    input wire clk,
    input wire rst_n,
    input wire en,
    output reg sclk,
    output wire rise_tick,
    output wire fall_tick
);
    reg [7:0] cnt;

    wire half_done = (cnt == HALF_DIV - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            sclk <= 0;
        end
        else if (!en) begin
            cnt <= 0;
            sclk <= 0;
        end
        else if (half_done) begin
            cnt <= 0;
            sclk <= ~sclk;
        end
        else begin 
            cnt <= cnt + 1;
        end
    end

    assign rise_tick = en && half_done && (sclk == 0);
    assign fall_tick = en && half_done && (sclk == 1);
endmodule