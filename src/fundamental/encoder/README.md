# 4-to-2 우선순위 인코더 (Encoder)

## 과정

1. 사양 정의 (입출력 및 `valid` 신호)
2. 진리표 작성
3. 포트 선언 (`reg`/`wire`)
4. `always @(*)` 안에서 `if-else`로 우선순위 구현 (래치 방지)
5. 테스트벤치 검증

## 1. 사양 정의

- 4비트 입력, 2비트 출력, 켜고 끄는 `en` 신호
- 입력이 `0000`일 때와 `0001`일 때 둘 다 `out = 00`이라 구분이 안 되므로 `valid` 신호가 필요
- 여러 비트가 동시에 1이면 높은 비트 우선

## 2. 진리표

| en | in[3:0] | out[1:0] | valid | 설명 |
|----|---------|----------|-------|------|
| 0 | xxxx | 00 | 0 | 꺼짐: 입력과 무관하게 출력 0 |
| 1 | 0000 | 00 | 0 | 눌린 입력 없음 |
| 1 | 0001 | 00 | 1 | in[0]만 1 |
| 1 | 0010 | 01 | 1 | in[1]만 1 |
| 1 | 0100 | 10 | 1 | in[2]만 1 |
| 1 | 1000 | 11 | 1 | in[3]만 1 |

`x`는 상관없음(don't care)이다. 우선순위 규칙으로 쓰면 `0110` 같은 입력까지 한 번에 정리된다.

| en | in[3:0] | out[1:0] | valid |
|----|---------|----------|-------|
| 0 | xxxx | 00 | 0 |
| 1 | 1xxx | 11 | 1 |
| 1 | 01xx | 10 | 1 |
| 1 | 001x | 01 | 1 |
| 1 | 0001 | 00 | 1 |
| 1 | 0000 | 00 | 0 |

## 3. 설계 코드

[`rtl/encoder.v`](rtl/encoder.v)

```verilog
module encoder_4to2(
    input wire en,
    input wire [3:0] in,
    output reg [1:0] out,
    output reg valid
);
always @(*)begin
    if(!en) begin
        valid = 0;
        out = 0;
    end
    else begin
        if (in[3]) begin
            out = 2'b11;
            valid = 1;
        end
        else if (in[2]) begin
            out = 2'b10;
            valid = 1;
        end
        else if (in[1]) begin
            out = 2'b01;
            valid = 1;
        end
        else if (in[0]) begin
            out = 2'b00;
            valid = 1;
        end
        else begin
            out = 0;
            valid = 0;
        end
    end
end
endmodule
```

- 마지막 `else`가 없다면 래치가 발생한다. `begin`과 `end`의 짝도 맞춰야 한다.
- `==`는 비교, `=`는 대입이다.
- `@(*)`는 읽는 신호 전부를 자동으로 감지 목록에 넣는다는 뜻이다.

## 4. 테스트벤치

[`tb/tb_encoder.v`](tb/tb_encoder.v)

```verilog
module tb_encoder;
    reg en;
    reg [3:0] in;
    wire [1:0] out;
    wire valid;

encoder_4to2 dut (.en(en), .in(in), .out(out), .valid(valid));

initial begin
    $monitor("t=%0t en=%b in=%b out=%b valid=%b", $time, en, in, out, valid);
    en = 0; in = 4'b1000; #10;
    en = 1; in = 4'b0001; #10;
    en = 1; in = 4'b0010; #10;
    en = 1; in = 4'b0100; #10;
    en = 1; in = 4'b1000; #10;
    en = 1; in = 4'b0110; #10;
    en = 1; in = 4'b0000; #10;
    $finish;
end
endmodule
```

DUT 연결(인스턴스) → `initial` 블록에서 값 정하고 `#10` 패턴 → `$monitor`와 `$finish`로 마무리하는 구조이다. `reg`와 `wire` 구분이 필수이다.

## 5. 시뮬레이션 결과 (Vivado)

![인코더 파형](docs/waveform.png)

| 시간(ns) | en | in | out | valid | 예측과 비교 |
|----------|----|----|-----|-------|------------|
| 0 | 0 | 8 (1000) | 0 (00) | 0 | 일치 |
| 10 | 1 | 1 (0001) | 0 (00) | 1 | 일치 |
| 20 | 1 | 2 (0010) | 1 (01) | 1 | 일치 |
| 30 | 1 | 4 (0100) | 2 (10) | 1 | 일치 |
| 40 | 1 | 8 (1000) | 3 (11) | 1 | 일치 |
| 50 | 1 | 6 (0110) | 2 (10) | 1 | 일치 |
| 60 | 1 | 0 (0000) | 0 (00) | 0 | 일치 |

모든 시험 입력에서 파형 결과가 진리표와 일치했다. `en = 0`일 때 출력이 0으로 차단되고, `0110` 같은 다중 입력에서는 높은 비트(`in[2]`)가 우선되었으며, `valid` 신호로 `0001`과 `0000`을 구분할 수 있다.
