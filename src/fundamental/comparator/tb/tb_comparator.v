module tb_comparator;
    localparam WIDTH = 4;
    reg  [WIDTH-1:0] A, B;
    wire GT, EQ, LT;
    integer i;

    comparator #(.WIDTH(WIDTH)) dut (.A(A), .B(B), .GT(GT), .EQ(EQ), .LT(LT));

    initial begin
        for (i = 0; i < 2**(2*WIDTH); i = i + 1) begin
            {A, B} = i;
            #10;
            $display("A=%b B=%b GT=%b EQ=%b LT=%b", A, B, GT, EQ, LT);
        end
        $finish;
    end
endmodule