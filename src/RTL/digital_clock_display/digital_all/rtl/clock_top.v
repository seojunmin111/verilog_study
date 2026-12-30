module clock_top #(
    parameter MAX = 100_000_000
)(
    input        clk,
    input        rst,
    output [6:0] seg_h1,
    output [6:0] seg_h0,
    output [6:0] seg_m1,
    output [6:0] seg_m0,
    output [6:0] seg_s1,
    output [6:0] seg_s0
);
    // 두 상자를 잇는 전선
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;

    // 시각을 계산하는 상자
    digital_clock_tick #(.MAX(MAX)) u_clock (
        .clk(clk),
        .rst(rst),
        .hour(hour),
        .min(min),
        .sec(sec)
    );

    // 불 모양으로 보여주는 상자
    clock_display u_display (
        .hour(hour),
        .min(min),
        .sec(sec),
        .seg_h1(seg_h1),
        .seg_h0(seg_h0),
        .seg_m1(seg_m1),
        .seg_m0(seg_m0),
        .seg_s1(seg_s1),
        .seg_s0(seg_s0)
    );
endmodule