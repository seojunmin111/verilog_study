# T 플립플롭 (T Flip-Flop)

## 1. 개념

T 플립플롭은 뒤집는 회로이다. 볼펜 똑딱이 같은 것이다. T = 1이면 뒤집고, T = 0이면 유지한다. 판단은 상승 에지에서 진행하며, 리셋 방식에 따라 동기식과 비동기식으로 나눌 수 있다.

| T | Q | Q(next) | 동작 |
|---|---|---------|------|
| 0 | 0 | 0 | 유지 |
| 0 | 1 | 1 | 유지 |
| 1 | 0 | 1 | 토글 |
| 1 | 1 | 0 | 토글 |

상태 방정식은 T와 Q가 다를 때만 1이니 XOR이다.

**Q(next) = T ⊕ Q = T·Q' + T'·Q**

## 2. 설계 코드

[`rtl/t_ff.v`](rtl/t_ff.v)

```verilog
module t_ff #(parameter SYNC = 0)(
    input wire t,
    input wire clk,
    input wire rst_n,
    output reg q
);
    generate 
        if(SYNC) begin: g_sync  // 1: 동기 리셋
            always @(posedge clk) 
                if(!rst_n) q <= 1'b0;
                else if (t == 1) q <= ~q;
        end else begin: g_async         // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else if (t == 1) q <= ~q;
        end
    endgenerate
endmodule
```

## 3. 테스트벤치

[`tb/tb_t_ff.v`](tb/tb_t_ff.v)

```verilog
module tb_t_ff;
    reg clk = 0;
    reg rst_n = 0;
    reg t = 0;
    reg  expected;
    wire q_s, q_a;
    integer i, errors = 0;

    t_ff #(.SYNC(1)) dut_sync  (.clk(clk), .rst_n(rst_n), .t(t), .q(q_s));
    t_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .t(t), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        // 1) 4가지 경우 검사
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk) rst_n = 0;  t = 0;       // Q = 0으로
            @(negedge clk) rst_n = 1;  t = i[1];    // 현재 Q 만들기
            @(negedge clk) t = i[0];                // 시험 입력
            expected = t ^ i[1];
            @(posedge clk); #1;
            if (q_s !== expected) errors = errors + 1;
            if (q_a !== expected) errors = errors + 1;
            $display("Q=%b T=%b | expected=%b sync=%b async=%b",
                     i[1], t, expected, q_s, q_a);
        end

        // 2) 리셋 검사
        @(negedge clk) rst_n = 0;  t = 0;
        @(negedge clk) rst_n = 1;  t = 1;           // Q를 1로
        @(negedge clk) rst_n = 0;  #1;              // 에지 전
        if (q_a !== 1'b0) errors = errors + 1;      // 비동기는 바로 0
        if (q_s !== 1'b1) errors = errors + 1;      // 동기는 아직 1
        @(posedge clk); #1;
        if (q_s !== 1'b0) errors = errors + 1;
        if (q_a !== 1'b0) errors = errors + 1;

        if (errors == 0) $display("PASS");
        else             $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![T 플립플롭 파형](docs/waveform.png)

| 시각 | 파형에서 보이는 것 |
|------|--------------------|
| 65ns | `T=1`로 0 → 1 토글 (`i=1`) |
| 95ns | `T=0`이라 1 **유지** (`i=2`) |
| 125ns | `T=1`로 1 → 0 토글 (`i=3`) |
| **70, 100, 150ns** | **`q_a`는 바로 0, `q_s`는 5ns 뒤 에지에서 0** |

여기서도 `q_s`가 동기식, `q_a`가 비동기식임을 알 수 있다.

## 5. 회로도

동기식 T 플립플롭

![동기식 T 플립플롭 회로도](docs/schematic_sync.png)

비동기식 T 플립플롭

![비동기식 T 플립플롭 회로도](docs/schematic_async.png)

아름답다.
