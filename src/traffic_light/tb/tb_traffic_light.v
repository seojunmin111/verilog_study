module tb_traffic_light;
    reg clk;
    reg rst;
    wire red;
    wire yellow;
    wire green;

    traffic_light dut (.clk(clk), .rst(rst), .red(red), .yellow(yellow), .green(green));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $monitor("time = %0t red=%b yellow=%b green=%b", $time, red, yellow, green);
        
        rst = 1; #12;
        rst = 0; #300;
        $finish;
    end
endmodule
