# ALU에 4비트 가감산기 넣기

## 1. 개념

ALU는 CPU의 계산기이다. 숫자 A, B와 연산 번호 op를 받아 결과 y를 내보낸다. 모든 연산 회로가 동시에 계산하고, MUX가 op를 보고 하나만 골라 내보낸다. 덧셈과 뺄셈은 [직접 만든 가감산기](../add_sub4/README.md) 하나가 같이 처리한다.

```
          op[0] ─► sub
                    │
A, B ─┬─► add_sub4 ─┴─► as_y ──► 00, 01 ┐
      ├─► AND ─────────────────► 10     ├ MUX ─► y
      └─► OR ──────────────────► 11     ┘
                                    ▲
                                    op
```

## 2. 설계 코드

> 함께 추가해야 하는 파일: [`add_sub4.v`](../add_sub4/rtl/add_sub4.v), [`adder.v`](../../../fundamental/Adder/rtl/adder.v)

[`rtl/alu_truct.v`](rtl/alu_truct.v)

```verilog
module alu_struct (
    input [3:0] a,
    input [3:0] b,
    input [1:0] op,
    output reg [3:0] y
);
    wire [3:0] as_y;      // 가감산기의 결과
    wire as_cout;   // 가감산기의 올림 (다음 단계에서 사용)

    add_sub4 u_as (.a(a), .b(b), .sub(op[0]), .y(as_y), .cout(as_cout));

    always @(*) begin
        case (op)
            2'b00:   y = as_y;    // 덧셈
            2'b01:   y = as_y;    // 뺄셈
            2'b10:   y = a & b;   // AND
            2'b11:   y = a | b;   // OR
            default: y = 4'b0000;
        endcase
    end
endmodule
```

`case` 부분이 MUX이다.

## 3. 테스트벤치

`for`문으로 모든 경우의 수(4 × 16 × 16 = 1024가지)를 확인했다.

[`tb/tb_alu_struct.v`](tb/tb_alu_struct.v)

```verilog
module tb_alu_struct;
    reg  [3:0] a;
    reg  [3:0] b;
    reg  [1:0] op;
    wire [3:0] y;

    reg  [3:0] expected;   // 정답
    integer i;
    integer j;
    integer k;
    integer errors;     // 틀린 개수

    alu_struct dut (.a(a), .b(b), .op(op), .y(y));

    initial begin
        errors = 0;

        for (k = 0; k < 4; k = k + 1) begin            // op: 0~3
            for (i = 0; i < 16; i = i + 1) begin       // a: 0~15
                for (j = 0; j < 16; j = j + 1) begin   // b: 0~15
                    // 1. 입력 넣기
                    op = k;
                    a  = i;
                    b  = j;

                    // 2. 정답 계산
                    case (k)
                        0:       expected = i + j;   // 덧셈
                        1:       expected = i - j;   // 뺄셈
                        2:       expected = i & j;   // AND
                        default: expected = i | j;   // OR
                    endcase

                    #0.5;   // 3. 회로가 계산할 시간 주기

                    // 4. 비교
                    if (y !== expected) begin
                        errors = errors + 1;
                        $display("ERROR: op=%b a=%b b=%b | y=%b expected=%b",
                                 op, a, b, y, expected);
                    end
                end
            end
        end

        // 5. 최종 결과
        if (errors == 0)
            $display("ALL PASS: 1024 cases");
        else
            $display("FAIL: errors = %0d", errors);

        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![ALU 파형](docs/waveform.png)

op가 0 → 1 → 2 → 3으로 바뀌면서 덧셈, 뺄셈, AND, OR을 차례로 시험한다.

```
ALL PASS: 1024 cases
```

## 5. 회로도

![ALU 회로도](docs/schematic.png)

아름답다.
