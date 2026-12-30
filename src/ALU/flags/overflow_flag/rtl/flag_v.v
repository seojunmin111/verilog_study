module flag_v (
    input is_arith,   // 덧셈, 뺄셈일 때 1
    input a3,         // A의 부호
    input bx3,        // 실제로 더해지는 B의 부호
    input y3,         // 결과의 부호
    output v
);
    assign v = is_arith & (a3 == bx3) & (y3 != a3);
endmodule