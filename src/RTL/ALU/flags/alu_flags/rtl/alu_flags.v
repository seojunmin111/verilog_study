module alu_flags (
    input [3:0] a,
    input [3:0] b,
    input [1:0] op,
    output reg [3:0] y,
    output [3:0] flags  // {Z,N,C,V}
);
    // 1. 내부 전선
    wire [3:0] as_y;
    wire as_cout;
    wire z;
    wire n;
    wire c;
    wire v;
    wire is_arith = ~op[1];
    wire bx3 = b[3] ^ op[0];

    // 2. 가감산기
    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(as_cout));

    // 3. MUX로 결과 고르기
    always @(*) begin
        case(op)
            2'b00: y = as_y;    // 덧셈
            2'b01: y = as_y;    // 뺄셈
            2'b10: y = a & b;   // AND
            2'b11: y = a | b;   // OR
            default: y = 4'b0000;
        endcase
    end

    // 4. 플래그
    flag_z u_z (.y(y), .z(z));
    flag_n u_n (.y(y), .n(n));
    flag_c u_c (.is_arith(is_arith), .cout(as_cout), .c(c));
    flag_v u_v (.is_arith(is_arith), .a3(a[3]), .bx3(bx3), .y3(as_y[3]), .v(v));

    // 5. 하나로 묶기
    assign flags = {z, n, c, v};
endmodule
