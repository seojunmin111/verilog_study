# 2-to-4 디코더 (Decoder)

## 과정

1. 사양 정리
2. 진리표 작성
3. 코드 작성
4. 테스트벤치 작성
5. 모든 경우의 수 확인

## 1. 사양 정리

- 입력 2비트 `in[1:0]`, 출력 4비트 `out[3:0]`, 제어 신호 `en`
- 입력 4가지가 모두 유효해서 `valid`와 우선순위가 필요하지 않다.

## 2. 진리표

| en | in[1:0] | out[3:0] |
|----|---------|----------|
| 0 | xx | 0000 |
| 1 | 00 | 0001 |
| 1 | 01 | 0010 |
| 1 | 10 | 0100 |
| 1 | 11 | 1000 |

## 3. 설계 코드

[`rtl/decoder.v`](rtl/decoder.v)

```verilog
module decoder_2to4 (
    input wire en,
    input wire [1:0] in,
    output reg [3:0] out
);
always @(*) begin
if (!en) begin
    out = 4'b0000;
end
else begin
    case (in)
        2'b00: out = 4'b0001;
        2'b01: out = 4'b0010;
        2'b10: out = 4'b0100;
        2'b11: out = 4'b1000;
        default: out = 4'b0000;
        endcase
    end
end
endmodule
```

## 4. 테스트벤치 (이중 for문, 모든 경우 검증)

[`tb/tb.decoder.v`](tb/tb.decoder.v)

```verilog
module tb_decoder;
    reg en;
    reg [1:0]in;
    wire [3:0]out;
    integer i, j;
    decoder_2to4 dut(.en(en), .in(in), .out(out));

    initial begin
        $monitor("t=%0t en=%b in=%b out=%b", $time, en, in, out);
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                en = i;
                in = j;
                #10;
            end
        end
        $finish;
    end
endmodule
```

## 5. 시뮬레이션 결과 (Vivado)

![디코더 파형](docs/waveform.png)

| 시간(ns) | en | in | out (이진) | out (16진) |
|----------|----|----|-----------|-----------|
| 0 | 0 | 00 | 0000 | 0 |
| 10 | 0 | 01 | 0000 | 0 |
| 20 | 0 | 10 | 0000 | 0 |
| 30 | 0 | 11 | 0000 | 0 |
| 40 | 1 | 00 | 0001 | 1 |
| 50 | 1 | 01 | 0010 | 2 |
| 60 | 1 | 10 | 0100 | 4 |
| 70 | 1 | 11 | 1000 | 8 |

예측표와 동일하다!

## 6. 회로도

![디코더 회로도](docs/schematic.png)

예쁘다!
