module tb_flag_v;
    reg [3:0] a;
    reg [3:0] b;
    reg [1:0] op;
    wire [3:0] as_y;
    wire cout;
    wire v;
    reg expected;
    integer i;
    integer j;
    integer k;
    integer errors;
    integer sa;    // 부호 있는 값
    integer sb;    // 부호 있는 값
    integer sr;    // 부호 있는 값

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(cout));
    flag_v   dut  (.is_arith(~op[1]), .a3(a[3]), .bx3(b[3] ^ op[0]),
                   .y3(as_y[3]), .v(v));

    initial begin
        errors = 0;
        for (k = 0; k < 4; k = k + 1)
            for (i = 0; i < 16; i = i + 1)
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;  a = i;  b = j;
                    sa = (i > 7) ? i - 16 : i;    // 0~15를 -8~7로
                    sb = (j > 7) ? j - 16 : j;
                    case (k)
                        0:       sr = sa + sb;
                        1:       sr = sa - sb;
                        default: sr = 0;          // AND, OR는 항상 V=0
                    endcase
                    expected = (sr > 7 || sr < -8);
                    #0.5;
                    if (v !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b V=%b expected=%b", op, a, b, v, expected);
                    end
                end
        if (errors == 0) $display("ALL PASS: 1024 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule