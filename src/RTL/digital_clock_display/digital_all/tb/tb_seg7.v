module tb_seg7;
    reg  [3:0] digit;
    wire [6:0] seg;
    wire       a, b, c, d, e, f, g;
    integer    i;

    seg7 dut (.digit(digit), .seg(seg));

    assign {a, b, c, d, e, f, g} = seg;

    initial begin
        for (i = 0; i < 10; i = i + 1) begin
            digit = i;
            #10;
            $display("digit = %0d   seg = %b", digit, seg);
            $display(" %s ",   a ? "_" : " ");
            $display("%s%s%s", f ? "|" : " ", g ? "_" : " ", b ? "|" : " ");
            $display("%s%s%s", e ? "|" : " ", d ? "_" : " ", c ? "|" : " ");
        end
        $finish;
    end
endmodule
