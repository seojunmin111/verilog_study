module flag_c (
    input is_arith,   // 덧셈, 뺄셈일 때 1
    input cout,       // 가감산기의 마지막 올림
    output c
);
    assign c = is_arith & cout;
endmodule