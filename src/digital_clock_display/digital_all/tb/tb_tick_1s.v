module tb_tick_1s;
    reg  clk;
    reg  rst;
    wire tick;

    tick_1s #(.MAX(5)) dut (.clk(clk), .rst(rst), .tick(tick));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $monitor("time=%0t cnt=%0d tick=%b", $time, dut.cnt, tick);

        rst = 1; #12;
        rst = 0; #200;
        $finish;
    end
endmodule
