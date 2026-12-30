module tb_alu;
	reg [3:0] a;
	reg [3:0] b;
	reg [1:0] op;
	wire [3:0] y;
	
	alu dut (.a(a), .b(b), .op(op), .y(y));
	
	initial begin 
		$monitor("op=%b a=%b b=%b y=%b", op, a, b, y);
		
		a = 4'b0000;
		b = 4'b0011;
		op = 2'b00; #10;
		op = 2'b01; #10;
		op = 2'b10; #10;
		op = 2'b11; #10;
		
		a = 4'b1111; b = 4'b0001; op = 2'b00; #10;
		a = 4'b0011; b = 4'b0101; op = 2'b01; #10;
		$finish;
	end
endmodule