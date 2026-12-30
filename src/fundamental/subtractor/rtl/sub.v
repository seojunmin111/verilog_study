module half_sub(
    input a,
    input b,
    output d, // 그 자리에 남는 차
    output bo // 윗자리에 빌려오면 1
);
    assign d = a ^ b;   // 서로 다르면 1
    assign bo = ~a & b; // b만 1일 때 빌림
endmodule

module full_sub(
    input a,
    input b,
    input bin,
    output d,
    output bout
);
    wire d1;
    wire bo1;
    wire bo2;
    
    half_sub h1(.a(a), .b(b), .d(d1), .bo(bo1));
    half_sub h2(.a(d1), .b(bin), .d(d), .bo(bo2));
    
    assign bout = bo1 | bo2;
endmodule

module sub_4bit(
    input [3:0] a,
    input [3:0] b,
    input bin,
    output [3:0] d,
    output bout
);
    wire b1;
    wire b2;
    wire b3;

    full_sub f0(.a(a[0]), .b(b[0]), .bin(bin), .d(d[0]), .bout(b1));
    full_sub f1(.a(a[1]), .b(b[1]), .bin(b1), .d(d[1]), .bout(b2));
    full_sub f2(.a(a[2]), .b(b[2]), .bin(b2), .d(d[2]), .bout(b3));
    full_sub f3(.a(a[3]), .b(b[3]), .bin(b3), .d(d[3]), .bout(bout));
endmodule

