module tb_decoder;
    reg en;
    reg [1:0]in;
    wire [3:0]out;
    integer i, j;
    decoder_2to4 dut(.en(en), .in(in), .out(out));

    initial begin
        $monitor("t=%0t en=%b in=%b out=%b", $time, en, in, out);
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                en = i;
                in = j;
                #10;
            end
        end
        $finish;
    end
endmodule
