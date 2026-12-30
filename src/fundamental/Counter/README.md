# 3비트 카운터 (Counter)

## 1. 개념

카운터는 상승 에지마다 1씩 세는 회로이다. 각 비트는 유지하거나 뒤집히기만 해서 T 플립플롭 3개로 만들 수 있다.

**뒤집히는 조건**

| 비트 | 조건 | T 입력 |
|------|------|--------|
| Q0 | 항상 | T0 = 1 |
| Q1 | Q0 = 1 | T1 = Q0 |
| Q2 | Q1, Q0 모두 1 | T2 = Q1·Q0 |

**진리표**

| 현재 Q2 Q1 Q0 | T2 T1 T0 | 다음 Q2 Q1 Q0 |
|---------------|----------|---------------|
| 000 | 001 | 001 |
| 001 | 011 | 010 |
| 010 | 001 | 011 |
| 011 | 111 | 100 |
| 100 | 001 | 101 |
| 101 | 011 | 110 |
| 110 | 001 | 111 |
| 111 | 111 | 000 |

상태 방정식은 T 플립플롭의 식 **Q(next) = T ⊕ Q**에 T 입력을 넣으면 된다.

- Q0(next) = 1 ⊕ Q0 = Q0'
- Q1(next) = Q0 ⊕ Q1
- Q2(next) = (Q1·Q0) ⊕ Q2

## 2. 설계 코드

> 이 모듈은 [`t_ff.v`](../FlipFlop/T_flipflop/rtl/t_ff.v)를 사용하므로 함께 추가해야 한다.

[`rtl/counter3.v`](rtl/counter3.v)

```verilog
module counter3 #(parameter SYNC = 0)(
    input wire clk,
    input wire rst_n,
    output wire [2:0] q
);
    t_ff #(.SYNC(SYNC)) u0 (.clk(clk), .rst_n(rst_n), .t(1'b1), .q(q[0]));
    t_ff #(.SYNC(SYNC)) u1 (.clk(clk), .rst_n(rst_n), .t(q[0]), .q(q[1]));
    t_ff #(.SYNC(SYNC)) u2 (.clk(clk), .rst_n(rst_n), .t(q[1] & q[0]), .q(q[2]));
endmodule
```

## 3. 테스트벤치

[`tb/tb_counter3.v`](tb/tb_counter3.v)

```verilog
module tb_counter3;
    reg clk = 0;
    reg rst_n = 0;
    reg [2:0] expected = 0;
    wire [2:0] q_s;
    wire [2:0] q_a;
    integer i;
    integer errors = 0;

    counter3 #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .q(q_s));
    counter3 #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        @(negedge clk) rst_n = 1; // 리셋 해제

        for(i = 0; i < 10; i = i + 1) begin
            @(posedge clk); #1;
            expected = expected + 1;
            if(q_s !== expected) errors = errors + 1;
            if(q_a !== expected) errors = errors + 1;
            $display("expected=%d sync=%d async=%d", expected, q_s, q_a);
        end

        if(errors == 0) $display("PASS");
        else            $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![카운터 파형](docs/waveform.png)

| 파형에서 보이는 것 | 이유 |
|--------------------|------|
| 처음에 `q_s`만 `x` | 동기 리셋은 5ns 에지에서야 적용 |
| 15ns부터 1씩 증가 | 상승 에지마다 한 번씩 셈 |
| 7 다음이 0 | 3비트라 올림은 버려짐 |
| `expected`가 1ns 늦게 바뀜 | 테스트벤치에서 `#1` 뒤에 갱신 |

## 5. 회로도

동기 리셋 카운터

![동기 리셋 카운터 회로도](docs/schematic_sync.png)

안의 회로도를 전부 펼치면 이렇게 된다.

![동기 리셋 카운터 회로도 (펼친 모습)](docs/schematic_sync_expanded.png)

비동기 리셋 카운터

![비동기 리셋 카운터 회로도](docs/schematic_async.png)

펼치면 이렇게 된다. 아름답진 않다.

![비동기 리셋 카운터 회로도 (펼친 모습)](docs/schematic_async_expanded.png)
