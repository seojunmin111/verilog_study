# JK 플립플롭 (JK Flip-Flop)

## 1. 개념

JK 플립플롭은 켜고, 끄고, 유지하고, 뒤집는 저장 회로이다. 클럭 에지에서 J, K 입력에 따라 출력 Q를 결정하는 1비트 저장 회로로, D 플립플롭 + 조합 회로이다. J는 스위치 켜기, K는 스위치 끄기와 비슷하다.

| J | K | Q(next) | 동작 |
|---|---|---------|------|
| 0 | 0 | Q | 유지 |
| 0 | 1 | 0 | 끄기 |
| 1 | 0 | 1 | 켜기 |
| 1 | 1 | Q' | 토글 |

- **동기식**: 클럭 상승 에지에서만 리셋을 확인한다.
- **비동기식**: `rst_n`이 0이 되면 클럭을 기다리지 않고 리셋한다.

상태 방정식: **Q(next) = J·Q' + K'·Q**

## 2. 설계 코드

[`rtl/jk_ff.v`](rtl/jk_ff.v)

```verilog
module jk_ff #(parameter SYNC = 0)(
    input wire clk,
    input wire rst_n,
    input wire j,
    input wire k,
    output reg q
);
    generate 
        if(SYNC) begin: g_sync  // 1: 동기 리셋
            always @(posedge clk) 
                if(!rst_n) q <= 1'b0;
                else case ({j,k})
                    2'b00: q <= q;      // 유지
                    2'b01: q <= 1'b0;   // 끄기
                    2'b10: q <= 1'b1;   // 켜기
                    2'b11: q <= ~q;     // 토글
                endcase
        end else begin: g_async         // 0: 비동기 리셋
            always @(posedge clk or negedge rst_n)
                if (!rst_n) q <= 1'b0;
                else case ({j,k})
                    2'b00: q <= q;      // 유지
                    2'b01: q <= 1'b0;   // 끄기
                    2'b10: q <= 1'b1;   // 켜기
                    2'b11: q <= ~q;     // 토글
                endcase
        end
    endgenerate
endmodule
```

## 3. 테스트벤치

`errors`와 `expected`를 이용하여 오류를 검증하고 `for`문으로 모든 경우의 수를 확인했다.

[`tb/tb_jk_ff.v`](tb/tb_jk_ff.v)

```verilog
module tb_jk_ff;
    reg clk = 0;
    reg rst_n = 0;
    reg j = 0;
    reg k = 0;
    reg expected;
    wire q_s;
    wire q_a;
    integer i;
    integer errors = 0;

    jk_ff #(.SYNC(1)) dut_sync (.clk(clk), .rst_n(rst_n), .j(j), .k(k), .q(q_s));
    jk_ff #(.SYNC(0)) dut_async (.clk(clk), .rst_n(rst_n), .j(j), .k(k), .q(q_a));

    always #5 clk = ~clk;

    initial begin
        @(negedge clk) rst_n = 1;  // 리셋 해제

        // 1) 8가지검사
        for(i = 0; i < 8; i = i + 1) begin
            @(negedge clk) j = i[2]; k = ~i[2]; // 현재 Q 만들기
            @(negedge clk) {j,k} = i[1:0];      // 시험 입력
            expected = (j & ~i[2]) | (~k & i[2]);
            @(posedge clk); #1;
            if(q_a !== expected) errors = errors + 1;
            if(q_s !== expected) errors = errors + 1;
            $display("Q=%b j=%b k=%b | expected=%b sync=%b async=%b",
                     i[2], j, k, expected, q_s, q_a);
        end
        // 2) 리셋 검사
        @(negedge clk) j =1; k = 0;             // Q를 1로
        @(negedge clk) rst_n = 0; #1;           // 에지 전
        if(q_a !== 1'b0) errors = errors + 1;   // 비동기는 바로 0
        if(q_s !== 1'b1) errors = errors + 1;   // 동기는 아직 1
        @(posedge clk); #1;
        if(q_s !== 1'b0) errors = errors + 1;   // 에지 후 0
        if(q_a !== 1'b0) errors = errors + 1;

        if(errors == 0) $display("PASS");
        else            $display("FAIL: errors=%0d", errors);
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![JK 플립플롭 파형](docs/waveform.png)

| 구간 | 볼 것 |
|------|-------|
| 0~5ns | `q_s`만 `x` (동기식은 첫 에지 전이라서) |
| 20~176ns | `j`, `k`가 8가지 경우를 차례로 시험 |
| **190ns** | `rst_n`이 내려가자 **`q_a`만 바로 0** |
| **195ns** | `q_s`는 상승 에지에서 0 |

즉, `q_s`가 동기식, `q_a`가 비동기식임을 알 수 있다.

## 5. 회로도

동기식 JK 플립플롭

![동기식 JK 플립플롭 회로도](docs/schematic_sync.png)

비동기식 JK 플립플롭

![비동기식 JK 플립플롭 회로도](docs/schematic_async.png)

아름답다.
