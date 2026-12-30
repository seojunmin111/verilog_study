module tb_counter3;
    reg clk = 0;
    reg rst_n = 0;
    reg [2:0] expected = 0;
    wire [2:0] q_s;
    wire [2:0] q_a;
    integer i;
    integer errors = 0;

    counter3 #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .q(q_s));
    counter3 #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        @(negedge clk) rst_n = 1; // 리셋 해제

        for(i = 0; i < 10; i = i + 1) begin
            @(posedge clk); #1;
            expected = expected + 1;
            if(q_s !== expected) errors = errors + 1;
            if(q_a !== expected) errors = errors + 1;
            $display("expected=%d sync=%d async=%d", expected, q_s, q_a);
        end

        if(errors == 0) $display("PASS");
        else            $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule