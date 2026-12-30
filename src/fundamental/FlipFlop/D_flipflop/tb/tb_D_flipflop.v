module tb_d_ff;
    reg clk = 0;
    reg rst_n; 
    reg d;
    wire q_s;
    wire q_a;

    d_ff #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .d(d), .q(q_s));
    d_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .d(d), .q(q_a));

    always #5 clk = ~clk;                   // 주기 10ns

    initial begin
        $timeformat(-9, 0, "ns", 0);
        $dumpfile("d_ff.vcd");
        $dumpvars(0, tb_d_ff);
        $monitor("t=%0t rst_n=%b sync=%b async=%b", $time, rst_n, q_s, q_a);
    end

    initial begin
        rst_n = 0; d = 1;                   // 0ns
        #8  rst_n = 1;                      // 8ns  해제
        #10 rst_n = 0;                      // 18ns 리셋
        #10 rst_n = 1;                      // 28ns 해제
        #12 $finish;                        // 40ns
    end
endmodule