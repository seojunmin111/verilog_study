module tb_uart_rx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] tx_data = 8'd5;
    wire line;  // tx와 rx를 이어주는 전선
    wire [7:0] rx_data;
    wire valid;

    uart_tx #(.DIV(10)) u_tx(.clk(clk), .rst(rst), .start(start), .data(tx_data), .tx(line));
    uart_rx #(.DIV(10)) u_rx(.clk(clk), .rst(rst), .rx(line), .data(rx_data), .valid(valid));

    always #5 clk = ~clk;

    always @(posedge valid) begin
        #1;
        if (rx_data == tx_data)
            $display("PASS: $0d", rx_data);
        else    
            $display("FAIL: sent %0d, got %0d", tx_data, rx_data);
    end

    initial begin
        #12 rst = 0;
        #8 start = 1;
        #10 start = 0;
        #1170 $finish;
    end
endmodule

        