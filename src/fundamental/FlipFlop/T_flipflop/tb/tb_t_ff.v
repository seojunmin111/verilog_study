module tb_t_ff;
    reg clk = 0;
    reg rst_n = 0;
    reg t = 0;
    reg  expected;
    wire q_s, q_a;
    integer i, errors = 0;

    t_ff #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .t(t), .q(q_s));
    t_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .t(t), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        // 1) 4가지 경우 검사
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk) rst_n = 0;  t = 0;       // Q = 0으로
            @(negedge clk) rst_n = 1;  t = i[1];    // 현재 Q 만들기
            @(negedge clk) t = i[0];                // 시험 입력
            expected = t ^ i[1];
            @(posedge clk); #1;
            if (q_s !== expected) errors = errors + 1;
            if (q_a !== expected) errors = errors + 1;
            $display("Q=%b T=%b | expected=%b sync=%b async=%b",
                     i[1], t, expected, q_s, q_a);
        end

        // 2) 리셋 검사
        @(negedge clk) rst_n = 0;  t = 0;
        @(negedge clk) rst_n = 1;  t = 1;           // Q를 1로
        @(negedge clk) rst_n = 0;  #1;              // 에지 전
        if (q_a !== 1'b0) errors = errors + 1;      // 비동기는 바로 0
        if (q_s !== 1'b1) errors = errors + 1;      // 동기는 아직 1
        @(posedge clk); #1;
        if (q_s !== 1'b0) errors = errors + 1;
        if (q_a !== 1'b0) errors = errors + 1;

        if (errors == 0) $display("PASS");
        else             $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule