module tb_alu_struct;
    reg  [3:0] a;
    reg  [3:0] b;
    reg  [1:0] op;
    wire [3:0] y;

    reg  [3:0] expected;   // 정답
    integer i;
    integer j;
    integer k;
    integer errors;     // 틀린 개수

    alu_struct dut (.a(a), .b(b), .op(op), .y(y));

    initial begin
        errors = 0;

        for (k = 0; k < 4; k = k + 1) begin            // op: 0~3
            for (i = 0; i < 16; i = i + 1) begin       // a: 0~15
                for (j = 0; j < 16; j = j + 1) begin   // b: 0~15
                    // 1. 입력 넣기
                    op = k;
                    a  = i;
                    b  = j;

                    // 2. 정답 계산
                    case (k)
                        0:       expected = i + j;   // 덧셈
                        1:       expected = i - j;   // 뺄셈
                        2:       expected = i & j;   // AND
                        default: expected = i | j;   // OR
                    endcase

                    #0.5;   // 3. 회로가 계산할 시간 주기

                    // 4. 비교
                    if (y !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b | y=%b expected=%b",
                                 op, a, b, y, expected);
                    end
                end
            end
        end

        // 5. 최종 결과
        if (errors == 0)
            $display("ALL PASS: 1024 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule