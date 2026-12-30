module tb_flag_c;
    reg [3:0] a;
    reg [3:0] b;
    reg [1:0] op;
    wire [3:0] as_y;
    wire cout;
    wire c;
    reg expected;
    integer i;
    integer j;
    integer k; 
    integer errors;

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(cout));
    flag_c   dut  (.is_arith(~op[1]), .cout(cout), .c(c));

    initial begin
        errors = 0;
        for (k = 0; k < 4; k = k + 1)
            for (i = 0; i < 16; i = i + 1)
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;  a = i;  b = j;
                    case (k)
                        0:       expected = (i + j > 15);  // 덧셈: 올림 발생
                        1:       expected = (i >= j);      // 뺄셈: A >= B
                        default: expected = 0;             // AND, OR
                    endcase
                    #0.5;
                    if (c !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b C=%b expected=%b", op, a, b, c, expected);
                    end
                end
        if (errors == 0) $display("ALL PASS: 1024 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule