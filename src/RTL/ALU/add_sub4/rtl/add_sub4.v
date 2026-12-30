module add_sub4 (
    input [3:0] a,
    input [3:0] b,
    input sub,    // 0: 덧셈, 1: 뺄셈
    output [3:0] y,
    output cout
);
    wire [3:0] bx; // bx는 뒤집기 전 b
    wire c1, c2, c3;

    assign bx[0] = b[0] ^ sub;
    assign bx[1] = b[1] ^ sub;
    assign bx[2] = b[2] ^ sub;
    assign bx[3] = b[3] ^ sub;

    full_adder fa0 (.a(a[0]), .b(bx[0]), .cin(sub), .s(y[0]), .cout(c1));
    full_adder fa1 (.a(a[1]), .b(bx[1]), .cin(c1),  .s(y[1]), .cout(c2));
    full_adder fa2 (.a(a[2]), .b(bx[2]), .cin(c2),  .s(y[2]), .cout(c3));
    full_adder fa3 (.a(a[3]), .b(bx[3]), .cin(c3),  .s(y[3]), .cout(cout));
endmodule