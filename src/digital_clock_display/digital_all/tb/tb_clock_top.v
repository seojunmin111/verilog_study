module tb_clock_top;
    reg        clk;
    reg        rst;
    wire [6:0] h1, h0, m1, m0, s1, s0;
    integer    t;

    clock_top #(.MAX(5)) dut (.clk(clk), .rst(rst),
        .seg_h1(h1), .seg_h0(h0), .seg_m1(m1),
        .seg_m0(m0), .seg_s1(s1), .seg_s0(s0));

    initial clk = 0;
    always #5 clk = ~clk;

    // 숫자 하나의 윗줄, 가운뎃줄, 아랫줄 그리기 (s = abcdefg)
    task top_line(input [6:0] s);
        $write(" %s  ", s[6] ? "_" : " ");
    endtask
    task mid_line(input [6:0] s);
        $write("%s%s%s ", s[1] ? "|" : " ", s[0] ? "_" : " ", s[5] ? "|" : " ");
    endtask
    task bot_line(input [6:0] s);
        $write("%s%s%s ", s[2] ? "|" : " ", s[3] ? "_" : " ", s[4] ? "|" : " ");
    endtask

    task draw;
        begin
            top_line(h1); top_line(h0); $write("  "); top_line(m1); top_line(m0); $write("  "); top_line(s1); top_line(s0); $write("\n");
            mid_line(h1); mid_line(h0); $write(". "); mid_line(m1); mid_line(m0); $write(". "); mid_line(s1); mid_line(s0); $write("\n");
            bot_line(h1); bot_line(h0); $write(". "); bot_line(m1); bot_line(m0); $write(". "); bot_line(s1); bot_line(s0); $write("\n\n");
        end
    endtask

    initial begin
        rst = 1; #12;
        rst = 0;
        for (t = 1; t <= 62; t = t + 1) begin
            repeat (5) @(negedge clk);     // 5클럭 = 1초
            if (t <= 3 || t >= 58) draw;
        end
        $finish;
    end
endmodule
