# 1-to-4 디멀티플렉서 (DEMUX)

## 1. 개념

디멀티플렉서는 하나의 입력을 여러 출력 중 하나로 보내주는 회로이다. 택배 하나를 네 곳 중 한 곳으로 배송하는 것과 비슷하다.

| S[1] | S[0] | Y3 | Y2 | Y1 | Y0 |
|------|------|----|----|----|----|
| 0 | 0 | 0 | 0 | 0 | D |
| 0 | 1 | 0 | 0 | D | 0 |
| 1 | 0 | 0 | D | 0 | 0 |
| 1 | 1 | D | 0 | 0 | 0 |

## 2. 설계 코드

처음에는 `case`문으로 네 가지 경우를 모두 적었다.

```verilog
module DEMUXto4(
    input wire D,
    input wire [1:0] S,
    output reg [3:0] Y
);
    always @(*) begin
        case(S)
        2'b00: Y = {1'b0, 1'b0, 1'b0, D};
        2'b01: Y = {1'b0, 1'b0, D, 1'b0};
        2'b10: Y = {1'b0, D, 1'b0, 1'b0};
        2'b11: Y = {D, 1'b0, 1'b0, 1'b0};
        endcase
    end
endmodule
```

하지만 너무 길고 복잡하여 더 줄였다. 아름답다.

[`rtl/DEMUX.v`](rtl/DEMUX.v)

```verilog
module DEMUXto4(
    input wire D,
    input wire [1:0] S,
    output reg [3:0] Y
);
    always @(*) begin
       Y = 4'b0000;
       Y[S] = D;
         
    end
endmodule
```

## 3. 테스트벤치

`for`문을 사용하여 모든 경우의 수(8가지)를 확인했다.

[`tb/tb_DEMUX.v`](tb/tb_DEMUX.v)

```verilog
module tb_DEMUXto4;
    reg D;
    reg [1:0] S;
    wire [3:0] Y;
    integer i;

    DEMUXto4 dut (.D(D), .S(S), .Y(Y));

    initial begin
        $monitor("S=%b D=%b -> Y=%b", S, D, Y);

        for(i = 0; i < 8; i = i + 1) begin
            {D,S} = i;
            #10;
        end

        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![DEMUX 파형](docs/waveform.png)

- D = 0이면 S가 바뀌어도 출력이 전부 0이다.
- D = 1이면 S를 따라 1의 위치가 왼쪽으로 한 칸씩 이동하는 것을 볼 수 있다.

## 5. 회로도

![DEMUX 회로도](docs/schematic.png)
