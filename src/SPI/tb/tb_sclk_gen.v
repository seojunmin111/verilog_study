`timescale 1ns/1ps

module tb_sclk_gen;
    reg clk = 0;
    reg rst_n = 0;
    reg en = 0;
    wire sclk;
    wire rise_tick;
    wire fall_tick;

    sclk_gen #(.HALF_DIV(5)) dut (.clk(clk), .rst_n(rst_n), .en(en), 
                                  .sclk(sclk), .rise_tick(rise_tick), .fall_tick(fall_tick));
    
    always #5 clk = ~clk;

    always @(posedge sclk) $display("%0d ns: SCLK up", $time);
    always @(negedge sclk) $display("%0d ns: SCLK down", $time);

    initial begin
        $dumpfile("sclk.vcd");
        $dumpvars(0, tb_sclk_gen);
        repeat (2) @(negedge clk);
        rst_n=1;
        @(negedge clk);
        en = 1;
        repeat (30) @(negedge clk);
        en = 0;
        repeat (5) @(negedge clk);
        $finish;
    end
endmodule