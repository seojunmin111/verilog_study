`timescale 1ns/1ps
module tb_spi;
    reg clk = 0;
    reg rst_n = 0; 
    reg start = 0;
    reg  [7:0] m_tx = 8'h00;
    reg [7:0] s_tx = 8'h00;    // 각자 보낼 값
    wire [7:0] m_rx; 
    wire [7:0] s_rx;                    // 각자 받은 값
    wire m_done; 
    wire s_done;
    wire sclk; 
    wire cs_n; 
    wire mosi;
    wire miso;        // SPI 선 4개

    spi_master #(.HALF_DIV(5)) u_master (
        .clk(clk), .rst_n(rst_n), .start(start),
        .tx_data(m_tx), .rx_data(m_rx), .done(m_done),
        .sclk(sclk), .cs_n(cs_n), .mosi(mosi), .miso(miso)
    );

    spi_slave u_slave (
        .clk(clk), .rst_n(rst_n),
        .tx_data(s_tx), .rx_data(s_rx), .done(s_done),
        .sclk(sclk), .cs_n(cs_n), .mosi(mosi), .miso(miso)
    );

    always #5 clk = ~clk;

    always @(posedge sclk)
        $display("%0d ns: MOSI = %b, MISO = %b", $time, mosi, miso);

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        @(negedge clk);
        m_tx  = 8'hA5;
        s_tx  = 8'h3C;
        start = 1;
        @(negedge clk);
        start = 0;

        @(posedge m_done);
        $display("%0d ns: master rx = %h, slave rx = %h", $time, m_rx, s_rx);

        repeat (5) @(negedge clk);
        $finish;
    end
endmodule