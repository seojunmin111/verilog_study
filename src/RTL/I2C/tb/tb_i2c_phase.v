`timescale 1ns/1ps
module tb_i2c_phase;
    reg clk;
    reg rst_n;
    reg en;
    wire [1:0] phase;

    i2c_phase #(.DIV(4)) dut (.clk(clk), .rst_n(rst_n), .en(en), .tick(tick), .phase(phase));

    wire bit_done = tick && (phase == 2'd3);
    wire scl_bit = (phase == 2'd1) || (phase == 2'd2);

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        en = 0;
        #22 rst_n = 1;
        @(negedge clk) en = 1;
        repeat (40) @(negedge clk);
        en = 0;
        #50 $finish;
    end
endmodule