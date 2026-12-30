module clock_display (
    input  [4:0] hour,
    input  [5:0] min,
    input  [5:0] sec,
    output [6:0] seg_h1,
    output [6:0] seg_h0,
    output [6:0] seg_m1,
    output [6:0] seg_m0,
    output [6:0] seg_s1,
    output [6:0] seg_s0
);
    // 1. 앞자리와 뒷자리로 나누기
    wire [3:0] hour_tens = hour / 10;
    wire [3:0] hour_ones = hour % 10;
    wire [3:0] min_tens  = min / 10;
    wire [3:0] min_ones  = min % 10;
    wire [3:0] sec_tens  = sec / 10;
    wire [3:0] sec_ones  = sec % 10;

    // 2. seg7 상자에 넣기
    seg7 u_h1 (.digit(hour_tens), .seg(seg_h1));
    seg7 u_h0 (.digit(hour_ones), .seg(seg_h0));
    seg7 u_m1 (.digit(min_tens),  .seg(seg_m1));
    seg7 u_m0 (.digit(min_ones),  .seg(seg_m0));
    seg7 u_s1 (.digit(sec_tens),  .seg(seg_s1));
    seg7 u_s0 (.digit(sec_ones),  .seg(seg_s0));
endmodule