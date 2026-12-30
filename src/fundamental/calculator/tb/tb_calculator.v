module tb_calculator();
	reg [5:0] x = 6'd4;
	reg [5:0] y = 6'd2;
		
	wire[6:0]  add;
	wire[6:0]  sub;
	wire[11:0]  mul;
	wire[5:0]  div;
		
calculator u_calculator(
	.x ( x ),
	.y ( y ),
		
	.add( add ),
	.sub ( sub ),
	.mul ( mul ),
	.div ( div )
);
initial begin
    x = 6'd4;  y = 6'd2;  #10;
    x = 6'd10; y = 6'd3;  #10;
    x = 6'd20; y = 6'd5;  #10;
    x = 6'd63; y = 6'd63; #10;
    x = 6'd3;  y = 6'd5;  #10;   
    x = 6'd7;  y = 6'd0;  #10;
    $finish;
end
endmodule