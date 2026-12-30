module tb_uart_rx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] tx_data = 8'd5;
    wire line;  // tx와 rx를 이어주는 전선
    wire [7:0] rx_data;
    wire valid;
    integer i;
    integer errors = 0;

    uart_tx #(.DIV(10)) u_tx(.clk(clk), .rst(rst), .start(start), .data(tx_data), .tx(line));
    uart_rx #(.DIV(10)) u_rx(.clk(clk), .rst(rst), .rx(line), .data(rx_data), .valid(valid));

    always #5 clk = ~clk;

    initial begin
        #12 rst = 0;
        #8;

    for(i = 0; i < 256; i = i + 1) begin
        tx_data = i;
        start = 1;
        #10 start = 0;

        @(posedge valid);
        #1;
        if(rx_data !== tx_data) begin
            errors = errors + 1;
            $display("FAIL: sent %0d, got %0d", tx_data, rx_data);
        end
        #104;
    end
    if (errors == 0)
        $display("ALL PASS");
    else
        $display("%0d errors", errors);
    $finish;
end
    initial begin
        #400000 $display("TIMEOUT");
        $finish;
    end
endmodule

        