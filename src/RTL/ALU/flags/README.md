# ALU 상태 플래그 (Z, N, C, V)

## 1. 개념

상태 플래그는 ALU의 계산에 영향을 주지 않는다. 결과 y는 플래그가 있든 없든 똑같다. 플래그는 계산이 끝난 뒤 "결과가 이런 상태"라고 알려주는 추가 출력이다.

| 플래그 | 알려주는 것 | 1이 되는 예 |
|--------|-------------|-------------|
| **Z** (Zero) | 결과가 0인가? | 5 − 5 = 0 |
| **N** (Negative) | 결과의 맨 앞 비트가 1인가? (부호 있게 보면 음수) | 3 − 5 = −2 |
| **C** (Carry) | 맨 윗자리에서 올림이 나왔나? | 15 + 1 = 16 |
| **V** (Overflow) | 부호 있는 결과가 −8~7을 벗어났나? | 7 + 1 = 8 |

예를 들어 A − B가 0이라면 Z가 1이 되고, CPU는 A와 B가 같다는 걸 알 수 있다.

가독성을 위해 플래그마다 모듈과 테스트벤치를 따로 만든 뒤, 하나의 ALU로 합쳤다.

1. [Zero 플래그](#2-zero-플래그)
2. [Negative 플래그](#3-negative-플래그)
3. [Carry 플래그](#4-carry-플래그)
4. [Overflow 플래그](#5-overflow-플래그)
5. [전체 ALU](#6-전체-alu)

---

## 2. Zero 플래그

y의 네 비트가 모두 0일 때만 1이다.

[`zero_flag/rtl/flag_z.v`](zero_flag/rtl/flag_z.v)

```verilog
module flag_z (
    input [3:0] y,
    output z
);
    assign z = (y == 4'b0000);
endmodule
```

[`zero_flag/tb/tb_flag_z.v`](zero_flag/tb/tb_flag_z.v)

```verilog
module tb_flag_z;
    reg [3:0] y;
    wire z;
    reg expected;
    integer i; 
    integer errors;

    flag_z dut (.y(y), .z(z));

    initial begin
        errors = 0;
        for (i = 0; i < 16; i = i + 1) begin
            y = i;
            expected = (i == 0);   // 0일 때만 1
            #1;
            $display("y=%b Z=%b", y, z);
            if (z !== expected) errors = errors + 1;
        end
        if (errors == 0) $display("ALL PASS: 16 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

---

## 3. Negative 플래그

y의 맨 앞 비트를 그대로 내보낸다. 회로라기보다는 전선 하나이고, 음수를 표현한다.

[`negetive_flag/rtl/flag_n.v`](negetive_flag/rtl/flag_n.v)

```verilog
module flag_n (
    input [3:0] y,
    output n
);
    assign n = y[3];
endmodule
```

[`negetive_flag/tb/tb_flag_n.v`](negetive_flag/tb/tb_flag_n.v)

```verilog
module tb_flag_n;
    reg [3:0] y;
    wire n;
    reg expected;
    integer i; 
    integer errors;

    flag_n dut (.y(y), .n(n));

    initial begin
        errors = 0;
        for (i = 0; i < 16; i = i + 1) begin
            y = i;
            expected = (i > 7);    // 8~15는 부호 있게 읽으면 음수
            #1;
            $display("y=%b N=%b", y, n);
            if (n !== expected) errors = errors + 1;
        end
        if (errors == 0) $display("ALL PASS: 16 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

---

## 4. Carry 플래그

가감산기의 cout을 내보내되, AND와 OR일 때는 `is_arith`가 0이라 막힌다.

| is_arith | cout | C |
|----------|------|---|
| 0 | 0 | 0 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | 1 |

[`carry_flag/rtl/flag_c.v`](carry_flag/rtl/flag_c.v)

```verilog
module flag_c (
    input is_arith,   // 덧셈, 뺄셈일 때 1
    input cout,       // 가감산기의 마지막 올림
    output c
);
    assign c = is_arith & cout;
endmodule
```

[`carry_flag/tb/tb_flag_c.v`](carry_flag/tb/tb_flag_c.v)

```verilog
module tb_flag_c;
    reg [3:0] a;
    reg [3:0] b;
    reg [1:0] op;
    wire [3:0] as_y;
    wire cout;
    wire c;
    reg expected;
    integer i;
    integer j;
    integer k; 
    integer errors;

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(cout));
    flag_c   dut  (.is_arith(~op[1]), .cout(cout), .c(c));

    initial begin
        errors = 0;
        for (k = 0; k < 4; k = k + 1)
            for (i = 0; i < 16; i = i + 1)
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;  a = i;  b = j;
                    case (k)
                        0:       expected = (i + j > 15);  // 덧셈: 올림 발생
                        1:       expected = (i >= j);      // 뺄셈: A >= B
                        default: expected = 0;             // AND, OR
                    endcase
                    #0.5;
                    if (c !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b C=%b expected=%b", op, a, b, c, expected);
                    end
                end
        if (errors == 0) $display("ALL PASS: 1024 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

---

## 5. Overflow 플래그

더하는 두 수의 부호가 같은데 결과의 부호가 다르면 1이다.

| a3 | bx3 | y3 | V | 의미 |
|----|-----|----|---|------|
| 0 | 0 | 0 | 0 | 양 + 양 = 양 |
| 0 | 0 | 1 | **1** | 양 + 양 = **음** ❌ |
| 0 | 1 | 0/1 | 0 | 부호가 다르면 범위를 못 벗어남 |
| 1 | 0 | 0/1 | 0 | 부호가 다르면 범위를 못 벗어남 |
| 1 | 1 | 0 | **1** | 음 + 음 = **양** ❌ |
| 1 | 1 | 1 | 0 | 음 + 음 = 음 |

[`overflow_flag/rtl/flag_v.v`](overflow_flag/rtl/flag_v.v)

```verilog
module flag_v (
    input is_arith,   // 덧셈, 뺄셈일 때 1
    input a3,         // A의 부호
    input bx3,        // 실제로 더해지는 B의 부호
    input y3,         // 결과의 부호
    output v
);
    assign v = is_arith & (a3 == bx3) & (y3 != a3);
endmodule
```

[`overflow_flag/tb/tb_flag_v.v`](overflow_flag/tb/tb_flag_v.v)

```verilog
module tb_flag_v;
    reg [3:0] a;
    reg [3:0] b;
    reg [1:0] op;
    wire [3:0] as_y;
    wire cout;
    wire v;
    reg expected;
    integer i;
    integer j;
    integer k;
    integer errors;
    integer sa;    // 부호 있는 값
    integer sb;    // 부호 있는 값
    integer sr;    // 부호 있는 값

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(cout));
    flag_v   dut  (.is_arith(~op[1]), .a3(a[3]), .bx3(b[3] ^ op[0]),
                   .y3(as_y[3]), .v(v));

    initial begin
        errors = 0;
        for (k = 0; k < 4; k = k + 1)
            for (i = 0; i < 16; i = i + 1)
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;  a = i;  b = j;
                    sa = (i > 7) ? i - 16 : i;    // 0~15를 -8~7로
                    sb = (j > 7) ? j - 16 : j;
                    case (k)
                        0:       sr = sa + sb;
                        1:       sr = sa - sb;
                        default: sr = 0;          // AND, OR는 항상 V=0
                    endcase
                    expected = (sr > 7 || sr < -8);
                    #0.5;
                    if (v !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b V=%b expected=%b", op, a, b, v, expected);
                    end
                end
        if (errors == 0) $display("ALL PASS: 1024 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

---

## 6. 전체 ALU

ALU에 4가지 상태 플래그를 다 넣었다.

> 함께 추가해야 하는 파일: 위의 플래그 모듈 4개, [`add_sub4.v`](../add_sub4/rtl/add_sub4.v), [`adder.v`](../../../fundamental/Adder/rtl/adder.v)

[`alu_flags/rtl/alu_flags.v`](alu_flags/rtl/alu_flags.v)

```verilog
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
```

[`alu_flags/tb/tb_alu_flags.v`](alu_flags/tb/tb_alu_flags.v)

```verilog
module tb_alu_flags;
    reg  [3:0] a;
    reg  [3:0] b;
    reg  [1:0] op;
    wire [3:0] y;
    wire [3:0] flags;

    reg  [3:0] expected;
    reg ez;     // 플래그 정답
    reg en;     // 플래그 정답
    reg ec;     // 플래그 정답
    reg ev;     // 플래그 정답
    integer i;
    integer j;
    integer k;
    integer sa;     // 부호 있는 값
    integer sb;     // 부호 있는 값
    integer sr;     // 부호 있는 값
    integer errors;

    alu_flags dut (.a(a), .b(b), .op(op), .y(y), .flags(flags));

    initial begin
        errors = 0;

        for (k = 0; k < 4; k = k + 1) begin
            for (i = 0; i < 16; i = i + 1) begin
                for (j = 0; j < 16; j = j + 1) begin
                    op = k;
                    a  = i;
                    b  = j;

                    // 0~15를 -8~7로 바꾸기
                    sa = (i > 7) ? i - 16 : i;
                    sb = (j > 7) ? j - 16 : j;
                    sr = 0;
                    ec = 0;

                    case (k)
                        0: begin expected = i + j; ec = (i + j > 15); sr = sa + sb; end
                        1: begin expected = i - j; ec = (i >= j);     sr = sa - sb; end
                        2:       expected = i & j;
                        default: expected = i | j;
                    endcase

                    en = (expected > 7);
                    ez = (expected == 0);
                    ev = (sr > 7 || sr < -8);

                    #0.5;

                    if (y !== expected || flags !== {ez, en, ec, ev}) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b | y=%b expected=%b | NZCV=%b expected=%b",
                                 op, a, b, y, expected, flags, {en, ez, ec, ev});
                    end
                end
            end
        end

        if (errors == 0)
            $display("ALL PASS: 1024 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![플래그가 있는 ALU 파형](alu_flags/docs/waveform.png)

| 위치 | 보이는 것 | 이유 |
|------|-----------|------|
| `op = 2`(AND), `a = 0` | `flags = 8` (`1000`) | 결과가 항상 0이라 **Z만** 1 |
| `op = 3`(OR), `a = 8`~`f` | `flags = 4` (`0100`) | A의 맨 앞 비트가 1이라 결과도 항상 1, **N만** 1 |
| `op = 2, 3` 전체 | `ec`, `ev`가 계속 0 | AND, OR에서는 `is_arith`가 0 |
| `op = 0, 1`의 `ec` | 폭이 점점 넓어짐 | A가 클수록 올림(A ≥ B)이 많아짐 |
| `op = 3`의 `ez` | 맨 처음 한 번만 1 | OR 결과가 0인 경우는 0 OR 0뿐 |

```
ALL PASS: 1024 cases
```

### 회로도

![플래그가 있는 ALU 회로도](alu_flags/docs/schematic.png)

개미집을 보는 것 같다. 아름답다.
