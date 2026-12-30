module tb_flag_n;
    reg [3:0] y;
    wire n;
    reg expected;
    integer i; 
    integer errors;

    flag_n dut (.y(y), .n(n));

    initial begin
        errors = 0;
        for (i = 0; i < 16; i = i + 1) begin
            y = i;
            expected = (i > 7);    // 8~15는 부호 있게 읽으면 음수
            #1;
            $display("y=%b N=%b", y, n);
            if (n !== expected) errors = errors + 1;
        end
        if (errors == 0) $display("ALL PASS: 16 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule