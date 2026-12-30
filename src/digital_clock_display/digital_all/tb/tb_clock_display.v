module tb_clock_display;
    reg  [4:0] hour;
    reg  [5:0] min;
    reg  [5:0] sec;
    wire [6:0] h1, h0, m1, m0, s1, s0;

    clock_display dut (.hour(hour), .min(min), .sec(sec),
        .seg_h1(h1), .seg_h0(h0), .seg_m1(m1),
        .seg_m0(m0), .seg_s1(s1), .seg_s0(s0));

    initial begin
        // 12:34:56을 넣으면 1, 2, 3, 4, 5, 6 모양이 나와야 한다
        hour = 12; min = 34; sec = 56; #10;

        if (h1 === 7'b0110000 && h0 === 7'b1101101 &&
            m1 === 7'b1111001 && m0 === 7'b0110011 &&
            s1 === 7'b1011011 && s0 === 7'b1011111)
            $display("PASS: 12:34:56");
        else
            $display("FAIL");

        $finish;
    end
endmodule
