`timescale 1ns / 1ps

module tb_counter;
    reg        clk;
    reg        rst;
    wire [3:0] count;

    counter uut (
        .clk(clk),
        .rst(rst),
        .count(count)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst = 1;
        #20;
        rst = 0;
        #200;
        $finish;
    end
endmodule