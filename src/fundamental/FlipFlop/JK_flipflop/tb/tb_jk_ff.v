module tb_jk_ff;
    reg clk = 0;
    reg rst_n = 0;
    reg j = 0;
    reg k = 0;
    reg expected;
    wire q_s;
    wire q_a;
    integer i;
    integer errors = 0;

    jk_ff #(.SYNC(1)) dut_sync (.clk(clk), .rst_n(rst_n), .j(j), .k(k), .q(q_s));
    jk_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .j(j), .k(k), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        @(negedge clk) rst_n = 1;  // 리셋 해제

        // 1) 8가지검사
        for(i = 0; i < 8; i = i + 1) begin
            @(negedge clk) j = i[2]; k = ~i[2]; // 현재 Q 만들기
            @(negedge clk) {j,k} = i[1:0];      // 시험 입력
            expected = (j & ~i[2]) | (~k & i[2]);
            @(posedge clk); #1;
            if(q_a !== expected) errors = errors + 1;
            if(q_s !== expected) errors = errors + 1;
            $display("Q=%b j=%b k=%b | expected=%b sync=%b async=%b",
                     i[2], j, k, expected, q_s, q_a);
        end
        // 2) 리셋 검사
        @(negedge clk) j =1; k = 0;             // Q를 1로
        @(negedge clk) rst_n = 0; #1;           // 에지 전
        if(q_a !== 1'b0) errors = errors + 1;   // 비동기는 바로 0
        if(q_s !== 1'b1) errors = errors + 1;   // 동기는 아직 1
        @(posedge clk); #1;
        if(q_s !== 1'b0) errors = errors + 1;   // 에지 후 0
        if(q_a !== 1'b0) errors = errors + 1;

        if(errors == 0) $display("PASS");
        else            $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule
