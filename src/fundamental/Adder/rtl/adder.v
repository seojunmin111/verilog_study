module half_adder(
    input a,
    input b,
    output s,
    output c
);
    assign s = a ^ b; // 합: 서로 다르면 1
    assign c = a & b; // 올림: 둘 다 1이면 1
endmodule

module full_adder(
    input a,
    input b,
    input cin,
    output s,
    output cout
);
    wire s1; // 첫 번째 반가산기의 합(a+b)
    wire c1; // 첫 번째 반가산기의 올림
    wire c2; // 두 번째 반가산기의 올림

    half_adder h1(.a(a), .b(b), .s(s1), .c(c1)); //  첫 번째 반가산기
    // half_ adder를 h1이라는 이름으로 사용, a에 a 연결, b에 b 연결, 중간 합 s1, 올림 c1x 
    half_adder h2(.a(s1), .b(cin), .s(s), .c(c2)); // 두 번째 반가산기
    // 첫 결과를 a 입력, 아랫자리 올림 b에 입력, 나온 합이 최종합이고 s에 입력, 올림을 c2에 저장
    assign cout = c1 | c2; // OR: 둘 중 하나라도 올림이면 1
endmodule

module adder_4bit(
    input [3:0] a,
    input [3:0] b,
    input cin,      // 최하위 자리 올림 입력
    output [3:0] s, // 4비트 합
    output cout     // 최종 올림
);
    wire c1; // 0 -> 1번 비트 올림
    wire c2; // 1 -> 2번 비트 올림
    wire c3; // 2 -> 3번 비트 올림

    full_adder f0(.a(a[0]), .b(b[0]), .cin(cin), .s(s[0]), .cout(c1));
    // 0번 비트
    full_adder f1(.a(a[1]), .b(b[1]), .cin(c1), .s(s[1]), .cout(c2));
    // 1번 비트
    full_adder f2(.a(a[2]), .b(b[2]), .cin(c2), .s(s[2]), .cout(c3));
    // 2번 비트
    full_adder f3(.a(a[3]), .b(b[3]), .cin(c3), .s(s[3]), .cout(cout));
    // 3번 비트 (최상위)
endmodule