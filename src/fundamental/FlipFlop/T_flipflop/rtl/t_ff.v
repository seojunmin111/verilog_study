module t_ff #(parameter SYNC = 0)(
    input wire t,
    input wire clk,
    input wire rst_n,
    output reg q
);
    generate 
        if(SYNC) begin: g_sync  // 1: 동기 리셋
            always @(posedge clk) 
                if(!rst_n) q <= 1'b0;
                else if (t == 1) q <= ~q;
        end else begin: g_async         // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else if (t == 1) q <= ~q;
        end
    endgenerate
endmodule