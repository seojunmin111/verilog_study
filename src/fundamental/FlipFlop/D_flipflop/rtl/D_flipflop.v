module d_ff #(parameter SYNC = 1) (
    input wire clk,
    input wire rst_n, 
    input wire d,
    output reg  q
);
    generate
        if (SYNC) begin : g_sync            // 1: 동기 리셋
            always @(posedge clk)
                if (!rst_n) q <= 1'b0;
                else        q <= d;
        end else begin : g_async            // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else        q <= d;
        end
    endgenerate
endmodule