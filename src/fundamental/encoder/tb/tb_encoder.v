 module tb_encoder;
    reg en;
    reg [3:0] in;
    wire [1:0] out;
    wire valid;

encoder_4to2 dut (.en(en), .in(in), .out(out), .valid(valid));

initial begin
    $monitor("t=%0t en=%b in=%b out=%b valid=%b", $time, en, in, out, valid);
    en = 0; in = 4'b1000; #10;
    en = 1; in = 4'b0001; #10;
    en = 1; in = 4'b0010; #10;
    en = 1; in = 4'b0100; #10;
    en = 1; in = 4'b1000; #10;
    en = 1; in = 4'b0110; #10;
    en = 1; in = 4'b0000; #10;
    $finish;
end
endmodule