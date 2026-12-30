# 4-to-1 멀티플렉서 (MUX)

## 1. 개념

4:1 멀티플렉서는 4개의 입력 중 하나를 골라 출력하는 회로이다. 일상생활의 TV 리모컨과 비슷하다.

| sel[1] | sel[0] | d0 | d1 | d2 | d3 | y |
|--------|--------|----|----|----|----|---|
| 0 | 0 | **0** | X | X | X | 0 |
| 0 | 0 | **1** | X | X | X | 1 |
| 0 | 1 | X | **0** | X | X | 0 |
| 0 | 1 | X | **1** | X | X | 1 |
| 1 | 0 | X | X | **0** | X | 0 |
| 1 | 0 | X | X | **1** | X | 1 |
| 1 | 1 | X | X | X | **0** | 0 |
| 1 | 1 | X | X | X | **1** | 1 |

## 2. 설계 코드

[`rtl/mux.v`](rtl/mux.v)

```verilog
module mux4(
    input wire d0, d1, d2, d3,
    input wire [1:0] sel,
    output reg y
);
    always @(*) begin
        case (sel)
            2'b00: y = d0;
            2'b01: y = d1;
            2'b10: y = d2;
            2'b11: y = d3;
        endcase
    end
endmodule
```

## 3. 테스트벤치

`for`문과 `if`문을 이용하여 모든 경우의 수(64가지)를 확인하였다.

[`tb/tb_mux.v`](tb/tb_mux.v)

```verilog
module tb_mux4;
    reg [3:0] d;      // 수정: 4비트 묶음으로 선언
    reg [1:0] sel;
    wire y;
    integer i;        // 반복 변수
    integer errors;   // 오류 개수

    mux4 dut (
        .d0(d[0]), .d1(d[1]), .d2(d[2]), .d3(d[3]),  // 수정
        .sel(sel), .y(y)
    );

    initial begin
        errors = 0;
        for (i = 0; i < 64; i = i + 1) begin  // 0부터 63까지 64번 반복
            {sel, d} = i;
            #10;
            if (y !== d[sel]) begin
                $display("ERROR: sel=%b d=%b y=%b", sel, d, y);  // 수정
                errors = errors + 1;
            end
        end
        $display("Test finished, errors = %0d", errors);
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![MUX 전체 파형](docs/waveform.png)

너무 길어서 글자가 작게 나온다. 처음 `sel`이 0인 부분을 확대하면

![MUX 확대 파형](docs/waveform_zoom.png)

이쁘게 나오는 걸 볼 수 있다. Tcl Console에서도 오류가 없음을 확인했다.

```
Test finished, errors = 0
```

## 5. 회로도

![MUX 회로도](docs/schematic.png)
