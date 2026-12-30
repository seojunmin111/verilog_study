# 가산기 (Adder)

반가산기 → 전가산기 → 4비트 가산기 순서로 만들었다. 세 모듈 모두 [`rtl/adder.v`](rtl/adder.v)에 있다.

## 1. 반가산기 (Half Adder)

1비트 2개를 더하는 회로이다.

| a | b | c (올림) | s (합) |
|---|---|----------|--------|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 0 |

## 2. 전가산기 (Full Adder)

`a`, `b`, `cin`을 더하는 회로이다. 여기서 `cin`은 아랫자리에서 올라온 올림을 받는 역할을 한다. 반가산기 2개로 만든다.

| a | b | cin | cout (올림) | s (합) |
|---|---|-----|-------------|--------|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 | 1 |
| 0 | 1 | 0 | 0 | 1 |
| 0 | 1 | 1 | 1 | 0 |
| 1 | 0 | 0 | 0 | 1 |
| 1 | 0 | 1 | 1 | 0 |
| 1 | 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 1 | 1 |

## 3. 4비트 가산기

4비트 두 수와 `cin`을 더한다. 각 자리의 `cout`이 다음 자리의 `cin`으로 연결된다. 7 + 5를 예로 들면 다음과 같다.

| 자리 | a | b | cin (받은 1) | 합계 | s (적는 수) | cout (넘기는 수) |
|------|---|---|--------------|------|-------------|------------------|
| 0번 (맨 오른쪽) | 1 | 1 | 0 | 2 | 0 | 1 |
| 1번 | 1 | 0 | 1 | 2 | 0 | 1 |
| 2번 | 1 | 1 | 1 | 3 | 1 | 1 |
| 3번 (맨 왼쪽) | 0 | 0 | 1 | 1 | 1 | 0 |

| a | b | cin | cout | s | 10진수 계산 |
|---|---|-----|------|---|-------------|
| 0000 | 0000 | 0 | 0 | 0000 | 0 + 0 = 0 |
| 0101 | 1000 | 0 | 0 | 1101 | 5 + 8 = 13 |
| 0111 | 0001 | 0 | 0 | 1000 | 7 + 1 = 8 |
| 1000 | 1000 | 0 | 1 | 0000 | 8 + 8 = 16 |
| 1111 | 0001 | 0 | 1 | 0000 | 15 + 1 = 16 |
| 1111 | 1111 | 1 | 1 | 1111 | 15 + 15 + 1 = 31 |

## 4. 설계 코드

[`rtl/adder.v`](rtl/adder.v)

```verilog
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
```

## 5. 테스트벤치

반가산기 + 전가산기 + 4비트 가산기를 합하여 작성하였다.

[`tb/tb_adder.v`](tb/tb_adder.v)

```verilog
module tb_adder;
//---------------반가산기---------------
    reg ha_a;
    reg ha_b;
    wire ha_s;
    wire ha_c;
//---------------전가산기---------------
    reg fa_a;
    reg fa_b;
    reg fa_cin;
    wire fa_s;
    wire fa_cout;
//---------------4비트 가산기---------------
    reg [3:0] a;
    reg [3:0] b;
    reg cin;
    wire [3:0] s;
    wire cout;
//---------------검사용 변수---------------
    integer i;          // 반복 횟수
    integer errors;     // 틀린 횟수
    reg [4:0] expected; // 정답 (최대 31 = 5비트)
//---------------회로 연결---------------
    half_adder dut_ha(.a(ha_a), .b(ha_b), .s(ha_s), .c(ha_c));
    full_adder dut_fa(.a(fa_a), .b(fa_b), .cin(fa_cin), .s(fa_s), .cout(fa_cout));
    adder_4bit dut_add(.a(a), .b(b), .cin(cin), .s(s), .cout(cout));
//---------------테스트---------------
    initial begin
        errors = 0;

        for(i=0; i < 4; i = i + 1) begin
            {ha_a, ha_b} = i;
            #10;
            expected = ha_a + ha_b;
            if({ha_c, ha_s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(HA): a=%b b=%b -> c =%b s=%b",
                         ha_a, ha_b, ha_c, ha_s);
            end
        end
    
        for(i = 0; i < 8; i = i + 1) begin
            {fa_a, fa_b, fa_cin} = i;
            #10;
            expected = fa_a + fa_b + fa_cin;
            if({fa_cout, fa_s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(FA): a=%b b=%b cin=%b -> cout =%b s=%b",
                         fa_a, fa_b, fa_cin, fa_cout, fa_s);
            end
        end

        for(i = 0; i < 512; i = i + 1) begin
            {cin, a, b} = i;
            #10;
            expected = a + b + cin;
            if({cout, s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(4bit): a=%b b=%b cin=%b -> %d (expected %d)",
                         a, b, cin, {cout, s}, expected);
            end
        end
//---------------최종 결과---------------
        if (errors == 0)
            $display("PASS: All cases passed (4 + 8 + 512 = 524 cases)");
        else
            $display("FAIL: %0d errors found", errors);
        $finish;
    end
endmodule
```

## 6. 시뮬레이션 결과 (Vivado)

![가산기 전체 파형](docs/waveform.png)

너무 길다! 살짝 확대하면 이러하다.

![가산기 확대 파형](docs/waveform_zoom.png)

**0~40ns (반가산기)**

| 시간(ns) | a b | c s |
|----------|-----|-----|
| 0~10 | 0 0 | 0 0 |
| 10~20 | 0 1 | 0 1 |
| 20~30 | 1 0 | 0 1 |
| 30~40 | 1 1 | 1 0 |

**40~120ns (전가산기)**

| 시간(ns) | a b cin | cout s |
|----------|---------|--------|
| 40~50 | 0 0 0 | 0 0 |
| 50~60 | 0 0 1 | 0 1 |
| 60~70 | 0 1 0 | 0 1 |
| 70~80 | 0 1 1 | 1 0 |
| 80~90 | 1 0 0 | 0 1 |
| 90~100 | 1 0 1 | 1 0 |
| 100~110 | 1 1 0 | 1 0 |
| 110~120 | 1 1 1 | 1 1 |

**120~600ns (4비트 가산기)**

| 시간(ns) | a | 결과 |
|----------|---|------|
| 120~280 | 0 | `s`가 `b`와 똑같음 (0 + b = b) |
| 280~440 | 1 | `s`가 `b`보다 1 큼 |
| 440~600 | 2 | `s`가 `b`보다 2 큼 |

(결과가 15를 넘으면 `cout`이 1이 되고 `s`는 0부터 다시 시작한다.)

```
PASS: All cases passed (4 + 8 + 512 = 524 cases)
```

## 7. 회로도

![가산기 회로도](docs/schematic.png)

아름답다!
