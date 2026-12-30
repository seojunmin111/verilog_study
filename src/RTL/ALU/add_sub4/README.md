# 4비트 가감산기 (Adder-Subtractor)

## 1. 개념

가산기 하나로 덧셈과 뺄셈을 모두 하는 회로이다. 뺄셈을 덧셈으로 바꿀 수 있기 때문이다.

**A − B = A + (~B) + 1**

2의 보수는 음수를 표현하는 방법으로, 비트를 모두 뒤집고 1을 더한다. B와 ~B를 더하면 항상 1111이고, 여기에 1을 더하면 4비트에서 0000이 된다.

```
        a3 bx3      a2 bx2      a1 bx1      a0 bx0
         │ │         │ │         │ │         │ │
cout ◄── fa3 ◄─c3── fa2 ◄─c2── fa1 ◄─c1── fa0 ◄── sub
          │           │           │           │
          y3          y2          y1          y0
```

전가산기에 XOR을 연결하여 B를 뒤집는 스위치를 만든다. (`bx = b ^ sub`)

| 계산 | 실제로 더하는 값 | cout | y |
|------|------------------|------|---|
| 6 + 3 | 0110 + 0011 + 0 | 0 | `1001` (9) |
| 6 − 2 | 0110 + 1101 + 1 | 1 | `0100` (4) |
| 3 − 5 | 0011 + 1010 + 1 | 0 | `1110` (−2) |

## 2. 설계 코드

> 이 모듈은 [`adder.v`](../../../fundamental/Adder/rtl/adder.v)의 `full_adder`를 사용하므로 함께 추가해야 한다.

[`rtl/add_sub4.v`](rtl/add_sub4.v)

```verilog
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
```

## 3. 테스트벤치

`for`문을 이용하여 모든 경우의 수(2 × 16 × 16 = 512가지)를 확인하였다.

[`tb/tb_add_sub.v`](tb/tb_add_sub.v)

```verilog
module tb_add_sub4;
    reg [3:0] a;
    reg [3:0]b;
    reg  sub;
    wire [3:0] y;
    wire cout;

    reg [3:0] expected;        // y의 정답
    reg expected_cout;   // cout의 정답
    integer i; 
    integer j; 
    integer k;
    integer errors;          // 틀린 개수

    add_sub4 dut (.a(a), .b(b), .sub(sub), .y(y), .cout(cout));

    initial begin
        errors = 0;

        for (k = 0; k < 2; k = k + 1) begin            // sub: 0, 1
            for (i = 0; i < 16; i = i + 1) begin       // a: 0~15
                for (j = 0; j < 16; j = j + 1) begin   // b: 0~15
                    // 1. 입력 넣기
                    sub = k;
                    a   = i;
                    b   = j;

                    // 2. 정답 계산
                    if (k == 0) begin
                        expected      = i + j;
                        expected_cout = (i + j > 15);
                    end else begin
                        expected      = i - j;
                        expected_cout = (i >= j);
                    end

                    #1;   // 3. 회로가 계산할 시간 주기

                    // 4. 비교
                    if (y !== expected || cout !== expected_cout) begin
                        errors = errors + 1;
                        $display("ERROR: sub=%b a=%d b=%d | y=%b expected=%b | cout=%b expected=%b",
                                 sub, a, b, y, expected, cout, expected_cout);
                    end
                end
            end
        end

        // 5. 최종 결과
        if (errors == 0)
            $display("ALL PASS: 512 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![가감산기 파형](docs/waveform.png)

```
ALL PASS: 512 cases
```

## 5. 회로도

![가감산기 회로도](docs/schematic.png)

이제 이 가감산기를 [ALU](../alu_struct/README.md)에 넣으면 된다.
