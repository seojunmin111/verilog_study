`timescale 1ns/1ps
module tb_async_fifo_wave;
    reg wr_clk;
    reg wr_rst_n;
    reg wr_en;
    reg [7:0] din;
    wire full;

    reg rd_clk;
    reg rd_rst_n;
    reg rd_en;
    wire [7:0] dout;
    wire empty;

    async_fifo dut (.wr_clk(wr_clk), .wr_rst_n(wr_rst_n), .wr_en(wr_en), .din(din), .full(full),
                    .rd_clk(rd_clk), .rd_rst_n(rd_rst_n), .rd_en(rd_en), .dout(dout), .empty(empty));

    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;    // 주기 10 ns

    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;    // 주기 14 ns

    initial begin
        wr_rst_n = 0;
        rd_rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 wr_rst_n = 1;
        rd_rst_n = 1;

        // 쓰기 요청 5번
        @(negedge wr_clk) wr_en = 1; din = 8'hA1;
        @(negedge wr_clk) din = 8'hB2;
        @(negedge wr_clk) din = 8'hC3;
        @(negedge wr_clk) din = 8'hD4;
        @(negedge wr_clk) din = 8'hE5;
        @(negedge wr_clk) wr_en = 0;

        // 읽기 요청 5번
        #30;
        @(negedge rd_clk) rd_en = 1;
        repeat (5) @(negedge rd_clk);
        rd_en = 0;

        #50 $finish;
    end
endmodule
