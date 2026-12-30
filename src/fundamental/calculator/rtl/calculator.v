module calculator(
	input wire[5:0] x,
	input wire[5:0] y,

	output wire[6:0] add,
	output wire[6:0] sub,
	output wire[11:0] mul,
	output wire[5:0] div
);
	assign add = x + y;
	assign sub = x - y;
	assign mul = x * y;
	assign div = x / y;
endmodule