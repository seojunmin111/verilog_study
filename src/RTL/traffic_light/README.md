# 신호등 (Traffic Light FSM)

신호등(FSM)은 지금 상태를 기억하다가 조건이 되면 다음 상태로 넘어가는 회로이다. 출력이 지금 상태만으로 정해지므로 무어(Moore) 머신이다.

## 1. 상태도

리셋 후 빨간불 → 5초 후 → 초록불 → 5초 후 → 노란불 → 2초 후 → 빨간불

![신호등 상태도](docs/state_diagram.png)

| 그림 | 뜻 | 코드에서 되는 것 |
|------|----|------------------|
| **동그라미** | 상태 (지금 무엇을 하는 중인가) | `localparam`으로 붙인 번호 |
| **화살표** | 다음에 갈 상태 | `case`문 안의 `next_state` |
| **화살표의 글자** | 넘어가는 조건 | `if`문 |
| **동그라미 안의 불** | 그 상태의 출력 | 출력용 `case`문 |
| **리셋 화살표** | 시작 상태 | `if (rst)` |

### ALU와 다른 점

ALU는 입력이 같으면 출력도 항상 같다. 신호등은 다음에 무엇을 켤지 알려면 지금 무슨 불인지 기억해야 한다. 그래서 상태를 기억하는 **플립플롭**과, 5초와 2초를 세는 **카운터**가 필요하다.

```
        ┌──────────── state ◄───────────────┐
        ▼                                   │
 done ─► 다음 상태 로직 ─ next_state ─► 상태 레지스터 ◄─ clk, rst
                                            │
                                            └─► 출력 로직 ─► red, yellow, green
```

## 2. 진리표와 상태 방정식

**상태 정의**

| 상태 | S1 S0 | 시간 | 켜지는 불 |
|------|-------|------|-----------|
| RED | 0 0 | 5클럭 | 빨강 |
| GREEN | 0 1 | 5클럭 | 초록 |
| YELLOW | 1 0 | 2클럭 | 노랑 |
| (사용 안 함) | 1 1 | | `default`로 처리 |

**상태 전이표** (D는 시간이 다 됐다는 신호 `done`)

| 현재 상태 | S1 | S0 | D | S1⁺ | S0⁺ | 다음 상태 |
|-----------|----|----|---|-----|-----|-----------|
| RED | 0 | 0 | 0 | 0 | 0 | RED (머묾) |
| RED | 0 | 0 | 1 | 0 | 1 | GREEN |
| GREEN | 0 | 1 | 0 | 0 | 1 | GREEN (머묾) |
| GREEN | 0 | 1 | 1 | 1 | 0 | YELLOW |
| YELLOW | 1 | 0 | 0 | 1 | 0 | YELLOW (머묾) |
| YELLOW | 1 | 0 | 1 | 0 | 0 | RED |
| 사용 안 함 | 1 | 1 | X | 0 | 0 | RED (`default`) |

표에서 결과가 1인 줄만 골라 식으로 만든다.

```
S1⁺ = S1'·S0·D  +  S1·S0'·D'
      (GREEN 끝)    (YELLOW 머묾)

S0⁺ = S1'·S0'·D  +  S1'·S0·D'
      (RED 끝)       (GREEN 머묾)
    = S1'·(S0 ⊕ D)
```

D 플립플롭은 입력이 그대로 다음 값이 되므로 이 식이 곧 플립플롭의 입력식이다.

**출력 진리표**

| S1 | S0 | red | yellow | green |
|----|----|-----|--------|-------|
| 0 | 0 | 1 | 0 | 0 |
| 0 | 1 | 0 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 1 | 1 | 0 | 0 |

```
red    = S1'·S0' + S1·S0     (둘이 같으면 1)
yellow = S1·S0'
green  = S1'·S0
```

## 3. 상태도를 코드로 옮기기

1. **상태에 번호 붙이기**: 회로는 RED라는 글자를 모르니 동그라미마다 2진수 번호를 붙인다. 신호는 지금 있는 곳(`state`)과 다음에 갈 곳(`next_state`) 두 개로 나눈다.
2. **상태를 기억하는 레지스터**: 클럭이 0에서 1로 바뀌거나 리셋이 0에서 1로 바뀔 때 실행한다. `rst`가 활성화면 RED로, 아니면 `next_state`를 `state`에 저장한다.
3. **화살표를 `case`문으로**: 동그라미 하나가 `case`의 한 줄이 되고, 거기서 나가는 화살표를 `if`로 쓴다. 상태도에 머문다는 화살표는 없지만 코드에는 꼭 `else`로 써야 한다. 없으면 래치가 발생한다.
4. **시간을 세는 카운터**: 클럭 1번을 1초라고 정했다. `limit`은 상태마다 머무는 시간이고, 5초를 0부터 세면 0, 1, 2, 3, 4이므로 `cnt == limit - 1`이면 `done`이 1이 된다. 리셋이거나 시간이 다 되면 0, 아니면 1 증가한다.
5. **상태별로 불 켜기**: `{red, yellow, green}` 3비트로 RED는 `100`, YELLOW는 `010`, GREEN은 `001`이다.

## 4. 설계 코드

[`rtl/traffic_light.v`](rtl/traffic_light.v)

```verilog
module traffic_light (
    input clk,
    input rst,
    output reg red,
    output reg yellow,
    output reg green
);
    // 1. 상태 지정
    localparam RED = 2'b00;
    localparam GREEN = 2'b01;
    localparam YELLOW = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;
    reg [2:0] cnt;
    reg [2:0] limit;
    wire done;

    // 상태 기억
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= RED;
        else
            state <= next_state;
    end
    
    // 2. 화살표 case문으로
    always @(*) begin
        case (state)
		    RED: if (done) next_state = GREEN;
			     else next_state = RED;
		    GREEN: if (done) next_state = YELLOW;
			        else next_state = GREEN;
    		YELLOW: if (done) next_state = RED;
	    		    else next_state = YELLOW;
		    default: next_state = RED;
	    endcase
    end

    // 3. 시간을 세는 카운터
    always @(*) begin
	    	case (state)
				RED: limit = 3'd5;
				GREEN: limit = 3'd5;
				YELLOW: limit = 3'd2;
				default: limit = 3'd5;
		endcase
    end

    assign done = (cnt == limit - 1);

    always @(posedge clk or posedge rst) begin
		if (rst)
				cnt <= 3'd0;
		else if (done)
				cnt <= 3'd0;  // 시간이 다 됐으면
		else
				cnt <= cnt + 1; // 시간이 아직 안 됐으면
end

    // 4. 상태별로 불 켜기
    always @(*) begin
		case (state)
				RED: {red, yellow, green} = 3'b100;
				GREEN: {red, yellow, green} = 3'b001;
				YELLOW: {red, yellow, green} = 3'b010;
				default: {red, yellow, green} = 3'b100;
		endcase
    end
endmodule
```

## 5. 테스트벤치

[`tb/tb_traffic_light.v`](tb/tb_traffic_light.v)

```verilog
module tb_traffic_light;
    reg clk;
    reg rst;
    wire red;
    wire yellow;
    wire green;

    traffic_light dut (.clk(clk), .rst(rst), .red(red), .yellow(yellow), .green(green));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $monitor("time = %0t red=%b yellow=%b green=%b", $time, red, yellow, green);
        
        rst = 1; #12;
        rst = 0; #300;
        $finish;
    end
endmodule
```

## 6. 시뮬레이션 결과 (Vivado)

![신호등 파형](docs/waveform.png)

빨강 → 초록 → 노랑 → 빨강 순서로 나온다. 초록 5클럭, 노랑 2클럭, 빨강 5클럭으로 길이도 맞다.

## 7. 회로도

![신호등 회로도](docs/schematic.png)

아름답다.
