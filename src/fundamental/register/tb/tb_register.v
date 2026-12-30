module tb_register8;
    reg clk = 0;
    reg rst;
    reg en;
    reg [7:0] d;
    wire [7:0] q;

    reg[7:0] expected;
    integer i;
    integer errors;

    always #5 clk = ~clk;

    register8 dut(.clk(clk), .rst(rst), .en(en), .d(d), .q(q));

    initial begin
        errors = 0;

        rst =1; en = 0; d = 0; // 시작 전에 리셋
        @(posedge clk); #1;
        expected = 8'h00;

        for(i = 0; i < 1024; i = i + 1) begin  
            @(negedge clk);
            {rst, en, d} = i;

            @(posedge clk);
            if(rst)                // rst가 1일때 -> 리셋
                expected = 8'b0;   // 리셋이니까 0 출력
            else if (en)           // rst가 0이고 저장 허가가 1
                expected = d;      // 입력 데이터가 들어옴
            #1;
            if(q !== expected) begin
                errors = errors + 1;
                $display("FAIL i=%0d q=%h expected=%h", i, q, expected);
                
            end
        end
        @(negedge clk);
        rst = 0; en = 1; d = 8'hA5;

        // 2. 저장을 끄고 d만 바꾸기
        @(negedge clk);
        en = 0; d = 8'h5A;

        // 3. 다음 상승 에지 후 확인
        @(posedge clk); #1;
        if (q !== 8'hA5) begin
            errors = errors + 1;
            $display("FAIL hold: q=%h expected=a5", q);
        end

        $display("done: errors=%0d", errors);
        $finish;
    end
endmodule
