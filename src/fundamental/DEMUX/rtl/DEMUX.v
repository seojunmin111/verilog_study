module DEMUXto4(
    input wire D,
    input wire [1:0] S,
    output reg [3:0] Y
);
    always @(*) begin
       Y = 4'b0000;
       Y[S] = D;
         
    end
endmodule