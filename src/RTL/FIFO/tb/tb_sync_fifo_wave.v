`timescale 1ns/1ps
module tb_sync_fifo_wave;
    reg clk;
    reg rst_n;
    reg wr_en;
    reg rd_en;
    reg [7:0] din;
    wire [7:0] dout;
    wire full;
    wire empty;

    sync_fifo dut (.clk(clk), .rst_n(rst_n), .wr_en(wr_en), .din(din), .rd_en(rd_en), .dout(dout),
                    .full(full), .empty(empty));
    
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 rst_n = 1;

        @(negedge clk) wr_en = 1; din = 8'hA1;
        @(negedge clk) din = 8'hB2;
        @(negedge clk) din = 8'hC3;
        @(negedge clk) din = 8'hD4;
        @(negedge clk) din = 8'hE5;
        @(negedge clk) wr_en = 0;

        @(negedge clk) rd_en= 1;
        repeat (5) @(negedge clk);
        rd_en = 0;

        #30 $finish;
    end
endmodule
