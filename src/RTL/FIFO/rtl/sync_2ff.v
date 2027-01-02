module sync_2ff(
    input wire clk,           // 받는 쪽 클럭
    input wire rst_n,         // 받는 쪽 리셋
    input wire [2:0] d,
    output reg [2:0] q
);
    reg [2:0] meta;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            meta <= 3'd0;
            q <= 3'd0;
        end
        else begin
            meta <= d;
            q <= meta;
        end
    end
endmodule