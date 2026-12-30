# 8비트 레지스터 (Register)

## 1. 개념

- 조합 회로는 입력만으로 출력이 정해지고, 순차 회로는 값을 기억한다. 레지스터는 순차 회로다.
- 래치는 clk = 1인 동안 입력을 따라가고, 플립플롭은 에지 순간에만 저장한다.

| clk | rst | en | d | q | 동작 |
|-----|-----|----|---|---|------|
| ↑ | 1 | X | X | 0 | 리셋 |
| ↑ | 0 | 1 | 0 | 0 | 0 저장 |
| ↑ | 0 | 1 | 1 | 1 | 1 저장 |
| ↑ | 0 | 0 | X | q | 유지 |
| ↑ 아님 | X | X | X | q | 유지 |

상태 방정식:

$$
q_i^{+} = \overline{rst}\cdot(en \cdot d_i + \overline{en}\cdot q_i)
$$

- $\overline{rst}$ : rst가 1이면 전체가 0 → 리셋 우선
- $en \cdot d_i$ : en이 1이면 새 값을 저장한다.
- $\overline{en} \cdot q_i$ : en이 0이면 기존 값을 유지한다.

## 2. 설계 코드

D 플립플롭 → 동기 리셋 → 인에이블 → 8비트 확장 순서로 설계하였다.

- **동기 리셋**: 리셋은 저장된 값을 정해진 초기값으로 되돌리는 기능이고, 동기는 클럭에 맞춰 동작한다는 뜻이다. 타이밍이 클럭 기준으로 정리되지만, 클럭이 없으면 리셋도 안 되고 에지 전에 사라지는 짧은 rst 신호를 놓칠 수 있다.
- **인에이블**: 이번 클럭에 새 값을 받을지 정하는 허가 신호이다. 클럭은 계속 뛰기 때문에 `en`이 없으면 레지스터가 매 에지마다 d를 덮어쓸 것이다.

[`rtl/register.v`](rtl/register.v)

```verilog
module register8(
    input wire clk,
    input wire rst,
    input wire en,
    input wire [7:0] d,
    output reg [7:0] q
);
    always @(posedge clk) begin
        if (rst)
            q<= 8'b0;
        else if (en)
            q <= d;

    end
endmodule
```

## 3. 테스트벤치

`for`문으로 입력 `{rst, en, d}` 1024가지를 확인하고, `expected`로 정답을, `errors`로 오류를 검사하였다.

[`tb/tb_register.v`](tb/tb_register.v)

```verilog
module tb_register8;
    reg clk = 0;
    reg rst;
    reg en;
    reg [7:0] d;
    wire [7:0] q;

    reg[7:0] expected;
    integer i;
    integer errors;

    always #5 clk = ~clk;

    register8 dut(.clk(clk), .rst(rst), .en(en), .d(d), .q(q));

    initial begin
        errors = 0;

        rst =1; en = 0; d = 0; // 시작 전에 리셋
        @(posedge clk); #1;
        expected = 8'h00;

        for(i = 0; i < 1024; i = i + 1) begin  
            @(negedge clk);
            {rst, en, d} = i;

            @(posedge clk);
            if(rst)                // rst가 1일때 -> 리셋
                expected = 8'b0;   // 리셋이니까 0 출력
            else if (en)           // rst가 0이고 저장 허가가 1
                expected = d;      // 입력 데이터가 들어옴
            #1;
            if(q !== expected) begin
                errors = errors + 1;
                $display("FAIL i=%0d q=%h expected=%h", i, q, expected);
                
            end
        end
        @(negedge clk);
        rst = 0; en = 1; d = 8'hA5;

        // 2. 저장을 끄고 d만 바꾸기
        @(negedge clk);
        en = 0; d = 8'h5A;

        // 3. 다음 상승 에지 후 확인
        @(posedge clk); #1;
        if (q !== 8'hA5) begin
            errors = errors + 1;
            $display("FAIL hold: q=%h expected=a5", q);
        end

        $display("done: errors=%0d", errors);
        $finish;
    end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![레지스터 전체 파형](docs/waveform.png)

굉장히 잘 안 보인다. 중요해 보이는 부분을 찾아 확대하면

![레지스터 확대 파형](docs/waveform_zoom.png)

| 시간(ns) | 일어난 일 |
|----------|-----------|
| 5,125 | 상승 에지. `en`이 1이라 `ff`를 저장하여 `q`가 `ff`가 된다 |
| 5,130 | `rst`가 1로 바뀌지만 하강 에지이므로 `q`는 이전 값 `ff`를 유지한다 |
| 5,135 | 다음 상승 에지에서 리셋이 적용되어 `q`가 0이 된다 |

여기 찾느라 눈 빠지는 줄 알았다.

## 5. 회로도

![레지스터 회로도](docs/schematic.png)
