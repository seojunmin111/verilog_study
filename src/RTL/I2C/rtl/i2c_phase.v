module i2c_phase #(
    parameter DIV = 250
)(
    input wire clk,
    input wire rst_n,
    input wire en,
    output wire tick,
    output reg [1:0] phase
);
    reg [$clog2(DIV)-1:0] cnt;

    assign tick = en && (cnt == DIV - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            phase <= 0;
        end
        else if (!en) begin
            cnt <= 0;
            phase <= 0;
        end
        else if (tick) begin
            cnt <= 0;
            phase <= phase + 1'b1;
        end
        else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule