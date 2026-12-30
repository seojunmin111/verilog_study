module counter3 #(parameter SYNC = 0)(
    input wire clk,
    input wire rst_n,
    output wire [2:0] q
);
    t_ff #(.SYNC(SYNC)) u0 (.clk(clk), .rst_n(rst_n), .t(1'b1), .q(q[0]));
    t_ff #(.SYNC(SYNC)) u1 (.clk(clk), .rst_n(rst_n), .t(q[0]), .q(q[1]));
    t_ff #(.SYNC(SYNC)) u2 (.clk(clk), .rst_n(rst_n), .t(q[1] & q[0]), .q(q[2]));
endmodule