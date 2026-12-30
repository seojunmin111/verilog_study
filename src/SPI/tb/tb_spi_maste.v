`timescale 1ns/1ps
module tb_spi_master;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg [7:0] tx_data = 8'h00;
    wire [7:0] rx_data;
    wire done;
    wire sclk;
    wire cs_n;
    wire mosi;

    spi_master #(.HALF_DIV(5)) dut(.clk(clk), .rst_n(rst_n), .start(start), .tx_data(tx_data),
                                   .rx_data(rx_data), .done(done), .sclk(sclk), .cs_n(cs_n),
                                   .mosi(mosi), .miso(mosi));
    always #5 clk = ~clk;

    always @(posedge sclk ) $display("%0d ns: MOSI = %b", $time, mosi);
    initial begin  
        repeat (2) @(negedge clk);
        rst_n = 1;
        @(negedge clk);
        tx_data = 8'hA5;
        start = 1;
        @(negedge clk);
        start = 0;

        @(posedge done);
        $display("%0d ns: done, rx_data = %h", $time, rx_data);

        repeat (5) @(negedge clk);
        $finish;
    end
endmodule