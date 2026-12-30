module comparator #(
    parameter WIDTH = 4
)(
    input [WIDTH-1:0] A,
    input [WIDTH-1:0] B,
    output GT, // A > B면 1
    output EQ, // A = B면 1
    output LT // A < B면 1
);
    assign GT = (A > B);
    assign EQ = (A == B);
    assign LT = (A < B);
endmodule