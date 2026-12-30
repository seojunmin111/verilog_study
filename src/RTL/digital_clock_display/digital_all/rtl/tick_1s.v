module tick_1s #(
    parameter MAX = 100_000_000      // 1초 동안의 클럭 수
)(
    input  clk,
    input  rst,
    output tick
);
    reg [26:0] cnt;

    assign tick = (cnt == MAX - 1);

    always @(posedge clk or posedge rst) begin
        if (rst)
            cnt <= 0;
        else if (tick)
            cnt <= 0;
        else
            cnt <= cnt + 1;
    end
endmodule