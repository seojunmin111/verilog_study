# 4비트 비교기 (Comparator)

## 1. 개념

비교기는 두 수의 크기를 비교하는 회로이다. 4비트 수 두 개 A, B를 비교해서 크다(GT), 같다(EQ), 작다(LT) 셋 중 하나만 1로 내보내는 조합 회로이다. 네 자리 가격표를 보고 뭘 살지 고민하는 것과 같다. ㅋㅋ

| A3, B3 | A2, B2 | A1, B1 | A0, B0 | GT | EQ | LT |
|--------|--------|--------|--------|----|----|----|
| A3 > B3 | × | × | × | 1 | 0 | 0 |
| A3 < B3 | × | × | × | 0 | 0 | 1 |
| A3 = B3 | A2 > B2 | × | × | 1 | 0 | 0 |
| A3 = B3 | A2 < B2 | × | × | 0 | 0 | 1 |
| A3 = B3 | A2 = B2 | A1 > B1 | × | 1 | 0 | 0 |
| A3 = B3 | A2 = B2 | A1 < B1 | × | 0 | 0 | 1 |
| A3 = B3 | A2 = B2 | A1 = B1 | A0 > B0 | 1 | 0 | 0 |
| A3 = B3 | A2 = B2 | A1 = B1 | A0 < B0 | 0 | 0 | 1 |
| A3 = B3 | A2 = B2 | A1 = B1 | A0 = B0 | 0 | 1 | 0 |

## 2. 설계 코드

[`rtl/comparator.v`](rtl/comparator.v)

```verilog
module comparator #(
    parameter WIDTH = 4
)(
    input [WIDTH-1:0] A,
    input [WIDTH-1:0] B,
    output GT, // A > B면 1
    output EQ, // A = B면 1
    output LT // A < B면 1
);
    assign GT = (A > B);
    assign EQ = (A == B);
    assign LT = (A < B);
endmodule
```

## 3. 테스트벤치

[`tb/tb_comparator.v`](tb/tb_comparator.v)

```verilog
module tb_comparator;
    localparam WIDTH = 4;
    reg  [WIDTH-1:0] A, B;
    wire GT, EQ, LT;
    integer i;

    comparator #(.WIDTH(WIDTH)) dut (.A(A), .B(B), .GT(GT), .EQ(EQ), .LT(LT));

    initial begin
        for (i = 0; i < 2**(2*WIDTH); i = i + 1) begin
            {A, B} = i;
            #10;
            $display("A=%b B=%b GT=%b EQ=%b LT=%b", A, B, GT, EQ, LT);
        end
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![비교기 전체 파형](docs/waveform.png)

너무 길어서 A가 1인 부분을 확대하여 보면

![비교기 확대 파형 (위에서부터 A, B, GT, EQ, LT)](docs/waveform_zoom.png)

B가 0일 때 GT가 1이고, B가 1일 때 EQ가 1, B가 2일 때부터 LT가 1인 모습을 볼 수 있다.

## 5. 회로도

![비교기 회로도](docs/schematic.png)

아름답다.
