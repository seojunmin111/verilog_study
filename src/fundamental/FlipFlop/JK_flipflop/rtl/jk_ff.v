module jk_ff #(parameter SYNC = 0)(
    input wire clk,
    input wire rst_n,
    input wire j,
    input wire k,
    output reg q
);
    generate 
        if(SYNC) begin: g_sync  // 1: 동기 리셋
            always @(posedge clk) 
                if(!rst_n) q <= 1'b0;
                else case ({j,k})
                    2'b00: q <= q;      // 유지
                    2'b01: q <= 1'b0;   // 끄기
                    2'b10: q <= 1'b1;   // 켜기
                    2'b11: q <= ~q;     // 토글
                endcase
        end else begin: g_async         // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else case ({j,k})
                    2'b00: q <= q;      // 유지
                    2'b01: q <= 1'b0;   // 끄기
                    2'b10: q <= 1'b1;   // 켜기
                    2'b11: q <= ~q;     // 토글
                endcase
        end
    endgenerate
endmodule