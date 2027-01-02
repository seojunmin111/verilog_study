`timescale 1ns/1ps
module tb_i2c_sda;
    reg m_low;
    reg s_low;
    wire m_in;
    wire s_in;
    wire sda;

    pullup (sda);

    i2c_sda master (.sda_low(m_low), .sda_in(m_in), .sda(sda));
    i2c_sda slave (.sda_low(s_low), .sda_in(s_in), .sda(sda));

    initial begin
        $monitor("%0t m_low=%b s_low=%b sda=%b", $time, m_low, s_low, sda);
        m_low = 0; s_low = 0; #10;
        m_low = 1; s_low = 0; #10;
        m_low = 0; s_low = 1; #10;
        m_low = 1; s_low = 1; #10;
    end
endmodule