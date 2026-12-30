# 감산기 (Subtractor)

반감산기 → 전감산기 → 4비트 감산기 순서로 만들었다. 세 모듈 모두 [`rtl/sub.v`](rtl/sub.v)에 있다.

## 1. 반감산기 (Half Subtractor)

a - b를 계산하는 단순 감산기이다.

| a | b | bo (빌림) | d (차) |
|---|---|-----------|--------|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 1 |
| 1 | 0 | 0 | 1 |
| 1 | 1 | 0 | 0 |

## 2. 전감산기 (Full Subtractor)

a - b - bin을 계산하는 회로이다. 반감산기 2개 + OR 1개로 구성한다.

| a | b | bin | bout (빌림) | d (차) |
|---|---|-----|-------------|--------|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 1 |
| 0 | 1 | 0 | 1 | 1 |
| 0 | 1 | 1 | 1 | 0 |
| 1 | 0 | 0 | 0 | 1 |
| 1 | 0 | 1 | 0 | 0 |
| 1 | 1 | 0 | 0 | 0 |
| 1 | 1 | 1 | 1 | 1 |

## 3. 4비트 감산기

4비트 a에서 b와 bin을 뺀다. 전감산기 4개를 직렬로 연결하여 구성한다.

| a | b | bin | bout | d | 10진수 계산 |
|---|---|-----|------|---|-------------|
| 0000 | 0000 | 0 | 0 | 0000 | 0 − 0 = 0 |
| 0101 | 0011 | 0 | 0 | 0010 | 5 − 3 = 2 |
| 1000 | 0001 | 0 | 0 | 0111 | 8 − 1 = 7 |
| 0011 | 0101 | 0 | 1 | 1110 | 3 − 5 = −2 |
| 0000 | 0001 | 0 | 1 | 1111 | 0 − 1 = −1 |
| 1111 | 1111 | 1 | 1 | 1111 | 15 − 15 − 1 = −1 |

```
         a0 b0         a1 b1           a2 b2          a3 b3
          │ │           │ │             │ │           │ │
bin ──▶ [ f0 ] ─b1──▶ [ f1 ] ─b2──▶ [ f2 ] ─b3──▶ [ f3 ] ──▶ bout
           │              │             │               │
           d0            d1             d2              d3
```

## 4. 설계 코드

[`rtl/sub.v`](rtl/sub.v)

```verilog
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
```

## 5. 테스트벤치

반감산기, 전감산기, 4비트 감산기를 합쳐서 만들었다. `errors`로 오류를, `expected`로 정답을 확인하고, `for`문으로 모든 경우의 수를 확인했다.

[`tb/tb_sub.v`](tb/tb_sub.v)

```verilog
module tb_subtractor;
//---------------반감산기---------------
    reg ha_a;
    reg ha_b;
    wire ha_d;
    wire ha_bo;
//---------------전감산기---------------
    reg fa_a;
    reg fa_b;
    reg fa_bin;
    wire fa_d;
    wire fa_bout;
//---------------4비트 감산기---------------
    reg [3:0] a;
    reg [3:0] b;
    reg bin;
    wire [3:0] d;
    wire bout;
//---------------검사용 변수---------------
    integer i;          // 반복 횟수
    integer errors;     // 틀린 횟수
    reg [4:0] expected; // 정답
//---------------회로 연결---------------
    half_sub dut_hs(.a(ha_a), .b(ha_b), .d(ha_d), .bo(ha_bo));
    full_sub dut_fs(.a(fa_a), .b(fa_b), .bin(fa_bin), .d(fa_d), .bout(fa_bout));
    sub_4bit dut_sub(.a(a), .b(b), .bin(bin), .d(d), .bout(bout));
//---------------테스트---------------
    initial begin
        errors = 0;

        for( i = 0; i < 4; i = i + 1) begin
            {ha_a, ha_b} = i;
            #10;
            expected = ha_a - ha_b;
            if({ha_bo, ha_d} !== expected[1:0]) begin
                errors = errors + 1;
                $display("ERROR(HS): a=%b b=%b -> b0=%b d=%b",
                         ha_a, ha_b, ha_bo, ha_d);
            end
        end

        for(i = 0; i < 8;  i = i + 1) begin
            {fa_a, fa_b, fa_bin} = i;
            #10; 
            expected = fa_a - fa_b - fa_bin;
            if({fa_bout, fa_d} !== expected[1:0]) begin
                errors = errors + 1;
                $display("ERROR(FS): a=%b b=%b bin=%b -> bout=%b d=%b",
                         fa_a, fa_b, fa_bin, fa_bout, fa_d);
            end
        end

        for (i = 0; i < 512; i = i + 1) begin
            {bin, a, b} = i;
            #10;
            expected = a - b - bin;
            if ({bout, d} !== expected) begin
                errors = errors + 1;
                $display("ERROR(4bit): a=%d b=%d bin=%b -> bout=%b d=%d",
                         a, b, bin, bout, d);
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

![감산기 전체 파형](docs/waveform.png)

굉장히 길다! 한 부분을 확대하여 분석하면

![감산기 확대 파형](docs/waveform_zoom.png)

| 시간 | 검사 내용 | 입력 | 결과 |
|------|-----------|------|------|
| 104~110ns | 전감산기 `i=6` | 1 − 1 − 0 | `bout=0`, `d=0` ✅ |
| 110~120ns | 전감산기 `i=7` (마지막) | 1 − 1 − 1 | `bout=1`, `d=1` ✅ |
| 120ns~ | 4비트 감산기 `i=0` (시작) | 0 − 0 − 0 | `bout=0`, `d=0` ✅ |

```
PASS: All cases passed (4 + 8 + 512 = 524 cases)
```

## 7. 회로도

![감산기 회로도](docs/schematic.png)

아름답다!
