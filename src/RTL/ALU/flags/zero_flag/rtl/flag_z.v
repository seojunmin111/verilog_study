 module flag_z (
    input [3:0] y,
    output z
);
    assign z = (y == 4'b0000);
endmodule