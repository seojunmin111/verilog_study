module tb_uart_tx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] data = 8'd5;
    wire tx;

    uart_tx #(.DIV(5)) dut (.clk(clk), .rst(rst), .start(start), .data(data), .tx(tx));

    always #5 clk = ~clk;

    initial begin
        #12 rst = 0;
        #8 start = 1;
        #10 start = 0;
        #570 $finish;
    end
endmodule