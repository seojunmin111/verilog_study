`timescale 1ns/1ps
// 슬레이브 없이 마스터만 실행: 주소를 보내고 NACK를 받아 Stop으로 끝나야 한다.
module tb_i2c_no_slave;
    reg        clk, rst_n, start, rw;
    reg  [6:0] addr;
    reg  [7:0] wdata;
    wire [7:0] rdata;
    wire       busy, ack_error;
    wire       scl, sda;

    pullup (scl);
    pullup (sda);

    i2c_master #(.DIV(4)) dut (
        .clk(clk), .rst_n(rst_n), .start(start), .rw(rw),
        .addr(addr), .wdata(wdata), .rdata(rdata),
        .busy(busy), .ack_error(ack_error), .scl(scl), .sda(sda)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0; start = 0; rw = 0; addr = 7'h50; wdata = 8'h3C;
        #22 rst_n = 1;
        @(negedge clk) start = 1;
        @(negedge clk) start = 0;
        wait (!busy);
        #100;
        $display("ack_error = %b", ack_error);
        $finish;
    end
endmodule
