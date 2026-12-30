`timescale 1ns/1ps

module tb_baud_gen;
    reg clk = 0;
    reg rst = 1;
    wire tick;

    baud_gen #(.DIV(5)) dut (.clk(clk), .rst(rst), .tick(tick));

    always #5 clk = ~clk;

    always @(posedge tick)
        $display("tick %0d ns", $time);

    initial begin
        #12 rst = 0;
        #200 $finish;
    end
endmodule