module tb_DEMUXto4;
    reg D;
    reg [1:0] S;
    wire [3:0] Y;
    integer i;

    DEMUXto4 dut (.D(D), .S(S), .Y(Y));

    initial begin
        $monitor("S=%b D=%b -> Y=%b", S, D, Y);

        for(i = 0; i < 8; i = i + 1) begin
            {D,S} = i;
            #10;
        end

        $finish;
    end
endmodule
     