module i2c_sda(
    input wire sda_low,
    output wire sda_in,
    inout wire sda
);
    assign sda = sda_low ? 1'b0 : 1'bz;
    assign sda_in = sda;
endmodule