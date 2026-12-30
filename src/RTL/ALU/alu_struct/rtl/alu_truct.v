module alu_struct (
    input [3:0] a,
    input [3:0] b,
    input [1:0] op,
    output reg [3:0] y
);
    wire [3:0] as_y;      // 가감산기의 결과
    wire as_cout;   // 가감산기의 올림 (다음 단계에서 사용)

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(as_cout));

    always @(*) begin
        case (op)
            2'b00:   y = as_y;    // 덧셈
            2'b01:   y = as_y;    // 뺄셈
            2'b10:   y = a & b;   // AND
            2'b11:   y = a | b;   // OR
            default: y = 4'b0000;
        endcase
    end
endmodule