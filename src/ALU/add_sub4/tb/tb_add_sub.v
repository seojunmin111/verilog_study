module tb_add_sub4;
    reg [3:0] a;
    reg [3:0]b;
    reg  sub;
    wire [3:0] y;
    wire cout;

    reg [3:0] expected;        // y의 정답
    reg expected_cout;   // cout의 정답
    integer i; 
    integer j; 
    integer k;
    integer errors;          // 틀린 개수

    add_sub4 dut (.a(a), .b(b), .sub(sub), .y(y), .cout(cout));

    initial begin
        errors = 0;

        for (k = 0; k < 2; k = k + 1) begin            // sub: 0, 1
            for (i = 0; i < 16; i = i + 1) begin       // a: 0~15
                for (j = 0; j < 16; j = j + 1) begin   // b: 0~15
                    // 1. 입력 넣기
                    sub = k;
                    a   = i;
                    b   = j;

                    // 2. 정답 계산
                    if (k == 0) begin
                        expected      = i + j;
                        expected_cout = (i + j > 15);
                    end else begin
                        expected      = i - j;
                        expected_cout = (i >= j);
                    end

                    #1;   // 3. 회로가 계산할 시간 주기

                    // 4. 비교
                    if (y !== expected || cout !== expected_cout) begin
                        errors = errors + 1;
                        $display("ERROR: sub=%b a=%d b=%d | y=%b expected=%b | cout=%b expected=%b",
                                 sub, a, b, y, expected, cout, expected_cout);
                    end
                end
            end
        end

        // 5. 최종 결과
        if (errors == 0)
            $display("ALL PASS: 512 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule