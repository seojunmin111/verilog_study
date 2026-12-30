# D 플립플롭 (D Flip-Flop)

## 1. 개념

플립플롭은 클럭의 상승 에지에서만 값을 저장하는 1비트 기억 소자이다. 래치는 en이 1인 동안 계속 통과하지만, 플립플롭은 에지 순간만 저장한다.

- **동기식**: 상승 에지에서만 리셋을 적용한다.
- **비동기식**: 리셋이 활성화되면 클럭을 기다리지 않고 바로 초기화한다.

**동기식 진리표**

| CLK | `rst_n` | D | Q(next) |
|-----|---------|---|---------|
| ↑ | 0 | X | 0 |
| ↑ | 1 | 0 | 0 |
| ↑ | 1 | 1 | 1 |
| 에지 아님 | X | X | Q (유지) |

**비동기식 진리표**

| CLK | `rst_n` | D | Q(next) |
|-----|---------|---|---------|
| **X** | 0 | X | 0 |
| ↑ | 1 | 0 | 0 |
| ↑ | 1 | 1 | 1 |
| 에지 아님 | **1** | X | Q (유지) |

상태 방정식: **Q(next) = D**

## 2. 설계 코드

파라미터 `SYNC`로 동기식과 비동기식을 구분했다. 1이면 동기식, 0이면 비동기식이다.

[`rtl/D_flipflop.v`](rtl/D_flipflop.v)

```verilog
module d_ff #(parameter SYNC = 1) (
    input wire clk,
    input wire rst_n, 
    input wire d,
    output reg  q
);
    generate
        if (SYNC) begin : g_sync            // 1: 동기 리셋
            always @(posedge clk)
                if (!rst_n) q <= 1'b0;
                else        q <= d;
        end else begin : g_async            // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else        q <= d;
        end
    endgenerate
endmodule
```

## 3. 테스트벤치

[`tb/tb_D_flipflop.v`](tb/tb_D_flipflop.v)

```verilog
module tb_d_ff;
    reg clk = 0;
    reg rst_n; 
    reg d;
    wire q_s;
    wire q_a;

    d_ff #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .d(d), .q(q_s));
    d_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .d(d), .q(q_a));

    always #5 clk = ~clk;                   // 주기 10ns

    initial begin
        $timeformat(-9, 0, "ns", 0);
        $dumpfile("d_ff.vcd");
        $dumpvars(0, tb_d_ff);
        $monitor("t=%0t rst_n=%b sync=%b async=%b", $time, rst_n, q_s, q_a);
    end

    initial begin
        rst_n = 0; d = 1;                   // 0ns
        #8  rst_n = 1;                      // 8ns  해제
        #10 rst_n = 0;                      // 18ns 리셋
        #10 rst_n = 1;                      // 28ns 해제
        #12 $finish;                        // 40ns
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![D 플립플롭 파형](docs/waveform.png)

`rst_n`이 0으로 내려가는 18ns를 보면 `q_a`는 바로 0이 되고, `q_s`는 25ns 상승 에지에서 0이 된다. 즉, `q_a`는 비동기식, `q_s`는 동기식이다.

## 5. 회로도

동기식 D 플립플롭이다. 아름답다.

![동기식 D 플립플롭 회로도](docs/schematic_sync.png)

비동기식 D 플립플롭이다. 회로도를 확인하기 위해 코드 기본값을 0으로 바꿨다.

![비동기식 D 플립플롭 회로도](docs/schematic_async.png)
