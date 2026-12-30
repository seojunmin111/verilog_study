module tb_alu_flags;
    reg  [3:0] a;
    reg  [3:0] b;
    reg  [1:0] op;
    wire [3:0] y;
    wire [3:0] flags;

    reg  [3:0] expected;
    reg ez;     // 플래그 정답
    reg en;     // 플래그 정답
    reg ec;     // 플래그 정답
    reg ev;     // 플래그 정답
    integer i;
    integer j;
    integer k;
    integer sa;     // 부호 있는 값
    integer sb;     // 부호 있는 값
    integer sr;     // 부호 있는 값
    integer errors;

    alu_flags dut (.a(a), .b(b), .op(op), .y(y), .flags(flags));

    initial begin
        errors = 0;

        for (k = 0; k < 4; k = k + 1) begin
            for (i = 0; i < 16; i = i + 1) begin
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;
                    a  = i;
                    b  = j;

                    // 0~15를 -8~7로 바꾸기
                    sa = (i > 7) ? i - 16 : i;
                    sb = (j > 7) ? j - 16 : j;
                    sr = 0;
                    ec = 0;

                    case (k)
                        0: begin expected = i + j; ec = (i + j > 15); sr = sa + sb; end
                        1: begin expected = i - j; ec = (i >= j);     sr = sa - sb; end
                        2:       expected = i & j;
                        default: expected = i | j;
                    endcase

                    en = (expected > 7);
                    ez = (expected == 0);
                    ev = (sr > 7 || sr < -8);

                    #0.5;

                    if (y !== expected || flags !== {ez, en, ec, ev}) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b | y=%b expected=%b | NZCV=%b expected=%b",
                                 op, a, b, y, expected, flags, {en, ez, ec, ev});
                    end
                end
            end
        end

        if (errors == 0)
            $display("ALL PASS: 1024 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule
