# UART (TX, RX, 보레이트 생성기)

선 하나로 8비트 데이터를 주고받는 직렬 통신이다.

## 폴더 구조

```
UART/
├── README.md
├── rtl/
│   ├── baud_gen.v          # 보레이트 생성기
│   ├── uart_tx.v           # 송신기
│   └── uart_rx.v           # 수신기
├── tb/
│   ├── tb_baud_gen.v
│   ├── tb_uart_tx.v
│   ├── tb_uart_rx.v        # 루프백 (값 1개)
│   └── tb_uart_rx_all.v    # 루프백 (0~255 전체)
└── docs/                   # 파형, 회로도
```

## 목차

1. [개념](#1-개념)
2. [보레이트 생성기](#2-보레이트-생성기)
3. [TX (송신기)](#3-tx-송신기)
4. [RX (수신기)](#4-rx-수신기)
5. [전체 값 루프백 테스트](#5-전체-값-루프백-테스트)

---

## 1. 개념

### 선 하나로 숫자 보내기: 직렬 통신

칩 A가 칩 B에게 8비트 값을 보내려고 할 때, 선 8개를 쓰면 한 번에 가지만 배선이 너무 많아진다. 그래서 선 하나로 한 비트씩 차례로 보낸다. 이것이 직렬 통신이다.

### 비트의 경계를 모른다: 보레이트

선이 한동안 1이었다면 1이 한 개인지 세 개인지 선만 봐서는 알 수 없다. 그래서 비트 하나를 얼마 동안 유지할지 미리 약속한다. 이 속도가 보레이트이다. 115200이면 1초에 115200비트이고, 비트 하나는 약 8.68 µs이다.

### 언제 시작하는지 모른다: 시작 비트

평소에는 선을 1로 두고, 보내기 직전에 0으로 떨어뜨린다. 전화벨처럼 "지금부터 보낸다"고 알리는 0이 시작 비트이다.

### 다음 시작을 알아볼 수 없다: 정지 비트

마지막 데이터가 0인데 바로 다음 시작 비트 0이 오면 구분이 안 된다. 그래서 끝날 때 선을 1로 되돌린다. 이것이 정지 비트이다. 그 덕분에 다음 시작 때 항상 1 → 0 변화가 생긴다.

```
1 ──┐     ┌──────────────────┬──────
    │시작 │ D0 D1 D2 ... D7  │ 정지
0   └─────┘                  │
```

### 받는 쪽은 비트의 한가운데를 읽는다

비트의 경계에서는 값이 바뀌는 중이라 잘못 읽을 수 있다. 그래서 시작 비트의 1 → 0 순간부터 시간을 재서, 가장 안정적인 각 비트의 가운데에서 읽는다.

| 필요한 일 | 만들 모듈 |
|-----------|-----------|
| 약속한 시간 재기 | 보레이트 생성기 |
| 시작 → 데이터 → 정지 순서로 내보내기 | TX |
| 시작을 감지하고 가운데에서 읽기 | RX |

TX의 출력을 RX의 입력에 연결해 보낸 값이 그대로 돌아오는지 보는 것이 **루프백 테스트**이다.

### 비트 읽기

`0110000001`이 들어왔을 때 시작 비트와 정지 비트를 자른다.

```
0 | 1 1 0 0 0 0 0 0 | 1
시작     데이터 8개     정지
```

도착한 순서대로 자릿값을 붙인다. UART는 가장 작은 자리(D0)부터 보낸다.

| 도착 순서 | 1번째 | 2번째 | 3번째 | 4번째 | 5번째 | 6번째 | 7번째 | 8번째 |
|-----------|-------|-------|-------|-------|-------|-------|-------|-------|
| 이름 | D0 | D1 | D2 | D3 | D4 | D5 | D6 | D7 |
| 자릿값 | 1 | 2 | 4 | 8 | 16 | 32 | 64 | 128 |
| 받은 비트 | **1** | **1** | 0 | 0 | 0 | 0 | 0 | 0 |

1인 자리만 더한다. 1 + 2 = 3

8비트로 표현할 수 있는 가장 큰 수는 255이다. 답이 255보다 크면 비트 수를 잘못 셌거나 시작/정지 비트가 섞인 것이다.

---

## 2. 보레이트 생성기

회로는 µs를 모르지만, 클럭이 몇 번 뛰었는지는 셀 수 있다. 100MHz 클럭은 1초에 1억 번 뛰고, UART는 1초에 115200비트를 보낸다.

**100,000,000 / 115,200 = 약 868**

즉, 클럭을 868번 세면 비트 하나의 시간이 지나간다. 다 셀 때마다 "지금!" 하고 알려주는 1클럭짜리 신호를 tick이라고 부른다.

[`rtl/baud_gen.v`](rtl/baud_gen.v)

```verilog
module baud_gen #(
    parameter DIV = 5
)(
    input wire clk,
    input wire rst,
    output reg tick
);
    reg [15:0] cnt;

    always @(posedge clk) begin
        if(rst) begin
            cnt <= 0;
            tick <= 0;
        end
        else if (cnt == DIV - 1) begin
            cnt <= 0;
            tick <= 1;
        end
        else begin
            cnt <= cnt + 1;
            tick <= 0;
        end
    end
endmodule
```

[`tb/tb_baud_gen.v`](tb/tb_baud_gen.v)

```verilog
`timescale 1ns/1ps

module tb_baud_gen;
    reg clk = 0;
    reg rst = 1;
    wire tick;

    baud_gen #(.DIV(5)) dut (.clk(clk), .rst(rst), .tick(tick));

    always #5 clk = ~clk;

    always @(posedge tick)
        $display("tick %0d ns", $time);

    initial begin
        #12 rst = 0;
        #200 $finish;
    end
endmodule
```

![보레이트 생성기 파형](docs/baud_gen_waveform.png)

시험에서는 `DIV = 5`이므로 클럭 5개마다 tick이 한 번씩 나온다.

---

## 3. TX (송신기)

TX는 시작 → 데이터 8개 → 정지를 순서대로 내보낸다. 그러려면 회로가 "지금 어디까지 했는지" 기억해야 하므로 상태 4개가 필요하다.

| 상태 | 하는 일 | tx 값 |
|------|---------|-------|
| IDLE | 할 일 없이 대기 | 1 |
| START | 시작 비트를 내보내는 중 | 0 |
| DATA | 데이터 비트를 하나씩 내보내는 중 | 현재 비트 |
| STOP | 정지 비트를 내보내는 중 | 1 |

```
IDLE  START     DATA      STOP  IDLE
 1  ┐       ┌ D0 ~ D7 ┬─── 1 ─── 1
    └── 0 ──┘
```

1. IDLE 상태로 대기하다가 `start` 신호가 오면 시작 비트로 간다.
2. 시작 비트를 내보내다가 tick이 들어오면 데이터로 간다.
3. 데이터를 다 내보내면 정지 비트를 내보낸다.
4. 정지 비트를 내보내고 다시 IDLE 상태로 대기한다.

### 설계 코드

[`rtl/uart_tx.v`](rtl/uart_tx.v)

```verilog
module uart_tx #(
    parameter DIV = 5
)(
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] data,
    output reg tx
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [1:0] state;
    reg [2:0] bit_cnt;
    reg [7:0] data_reg;
    wire tick;

    baud_gen #(.DIV(DIV)) u_baud (.clk(clk), .rst(rst | state == IDLE), .tick(tick));

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            bit_cnt <= 0;
            data_reg <= 0;
        end
        else begin
            case(state)
                IDLE: if(start) begin
                    data_reg <= data;
                    bit_cnt <= 0;
                    state <= START;
                end
                START: if(tick) 
                    state <= DATA;
                DATA: if(tick) begin
                    if (bit_cnt == 7)
                        state <= STOP;
                    else
                        bit_cnt <= bit_cnt + 1;
                end
                STOP: if(tick)
                    state <= IDLE;
            endcase
        end
    end

    always @(*) begin
        case (state)
            IDLE: tx = 1;
            START: tx = 0;
            DATA: tx = data_reg[bit_cnt];
            STOP: tx = 1;
            default: tx = 1;
        endcase
    end
endmodule
```

### 테스트벤치

[`tb/tb_uart_tx.v`](tb/tb_uart_tx.v)

```verilog
module tb_uart_tx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] data = 8'd5;
    wire tx;

    uart_tx #(.DIV(5)) dut (.clk(clk), .rst(rst), .start(start), .data(data), .tx(tx));

    always #5 clk = ~clk;

    initial begin
        #12 rst = 0;
        #8 start = 1;
        #10 start = 0;
        #570 $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![TX 파형](docs/uart_tx_waveform.png)

5(`00000101`)를 D0부터 보내므로 시작 비트 0 다음에 1, 0, 1, 0, 0, 0, 0, 0이 나오고 정지 비트 1로 끝난다.

### 회로도

RTL 회로도

![TX RTL 회로도](docs/uart_tx_rtl_schematic.png)

합성 후 회로도

![TX 합성 후 회로도](docs/uart_tx_schematic.png)

---

## 4. RX (수신기)

RX도 TX와 비슷하게 IDLE → START → DATA → STOP으로 움직인다. RX가 세어야 하는 것은 **시간**과 **비트 번호** 두 가지이다.

### 비트 가운데에서 읽기 (mid-bit sampling)

안전하게 비트 중간까지 기다린 뒤 읽는다. 비트 하나가 10클럭이라면 START에서는 반 비트인 5클럭을, 그 뒤로는 10클럭씩 기다린다. 처음에 5클럭이 아니라 10클럭을 기다리면 비트의 끝자락에서 읽게 되어, 옆 비트를 잘못 읽는 일이 생길 수 있다.

| 상태 | 하는 일 | 스톱워치가 재는 시간 |
|------|---------|----------------------|
| IDLE | 선이 0으로 떨어지기를 기다림 | 재지 않음 |
| START | 아직 0인지 확인 | 반 비트 |
| DATA | 보고 적기 × 8번 | 한 비트씩 |
| STOP | 정지 비트를 확인하고 `valid` | 한 비트 |

D7까지 읽고 정지 비트가 1인 것을 확인한 순간 `valid`(유효)가 올라와야 한다. 정지 비트가 0이면 `valid`는 올라오면 안 된다.

### TX와 RX는 거울이다

| | TX | RX |
|---|----|----|
| 역할 | 바이트를 비트로 **풀어서 내보냄** | 비트를 **모아서** 바이트로 만듦 |
| 출발 신호 | `start` | 선이 1 → 0으로 떨어짐 |
| 완료 신호 | 없음 (나중에 추가 가능) | `valid` |
| 시간 재기 | 한 비트씩 | 처음만 반 비트, 그 뒤 한 비트씩 |

### 설계 코드

[`rtl/uart_rx.v`](rtl/uart_rx.v)

```verilog
module uart_rx #(
    parameter DIV = 10
)(
    input wire clk,
    input wire rst,
    input wire rx,
    output reg [7:0] data,
    output reg valid
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [1:0] state;
    reg [15:0] cnt;
    reg [2:0] bit_cnt;
    reg [7:0] data_reg;

    always @(posedge clk) begin
        if (rst) begin 
            state <= IDLE;
            cnt <= 0;
            bit_cnt <= 0;
            data_reg <= 0;
            data <= 0;
            valid <= 0;

        end
        else begin
            valid <= 0;
            case(state)
                IDLE: if(rx == 0) begin 
                    cnt <= 0;
                    state <= START;
                end
                START: if (cnt == DIV/2 - 1) begin
                    cnt <= 0;
                    if (rx == 0)
                        state <= DATA;
                    else
                        state <= IDLE;
                end 
                    else
                        cnt <= cnt + 1;
                DATA: if (cnt == DIV - 1) begin
                    cnt <= 0;
                    data_reg[bit_cnt] <= rx;
                    if (bit_cnt == 7) begin
                        bit_cnt <= 0;
                        state   <= STOP;
                    end 
                        else
                            bit_cnt <= bit_cnt + 1;
                end 
                    else
                        cnt <= cnt + 1;
                STOP: if (cnt == DIV - 1) begin
                    cnt <= 0;
                    if (rx == 1) begin
                        data  <= data_reg;
                        valid <= 1;
                    end
                    state <= IDLE;
                end 
                    else
                        cnt <= cnt + 1;
            endcase
        end
    end
endmodule
```

### 테스트벤치 (루프백)

[`tb/tb_uart_rx.v`](tb/tb_uart_rx.v)

```verilog
module tb_uart_rx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] tx_data = 8'd5;
    wire line;  // tx와 rx를 이어주는 전선
    wire [7:0] rx_data;
    wire valid;

    uart_tx #(.DIV(10)) u_tx(.clk(clk), .rst(rst), .start(start), .data(tx_data), .tx(line));
    uart_rx #(.DIV(10)) u_rx(.clk(clk), .rst(rst), .rx(line), .data(rx_data), .valid(valid));

    always #5 clk = ~clk;

    always @(posedge valid) begin
        #1;
        if (rx_data == tx_data)
            $display("PASS: $0d", rx_data);
        else    
            $display("FAIL: sent %0d, got %0d", tx_data, rx_data);
    end

    initial begin
        #12 rst = 0;
        #8 start = 1;
        #10 start = 0;
        #1170 $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![RX 루프백 파형](docs/uart_rx_waveform.png)

TX가 보낸 5를 RX가 그대로 받고, 마지막에 `valid`가 올라온다.

---

## 5. 전체 값 루프백 테스트

0~255까지 모든 경우의 수를 보내고 받은 값을 비교한다.

[`tb/tb_uart_rx_all.v`](tb/tb_uart_rx_all.v)

```verilog
module tb_uart_rx;
    reg clk = 0;
    reg rst = 1;
    reg start = 0;
    reg [7:0] tx_data = 8'd5;
    wire line;  // tx와 rx를 이어주는 전선
    wire [7:0] rx_data;
    wire valid;
    integer i;
    integer errors = 0;

    uart_tx #(.DIV(10)) u_tx(.clk(clk), .rst(rst), .start(start), .data(tx_data), .tx(line));
    uart_rx #(.DIV(10)) u_rx(.clk(clk), .rst(rst), .rx(line), .data(rx_data), .valid(valid));

    always #5 clk = ~clk;

    initial begin
        #12 rst = 0;
        #8;

    for(i = 0; i < 256; i = i + 1) begin
        tx_data = i;
        start = 1;
        #10 start = 0;

        @(posedge valid);
        #1;
        if(rx_data !== tx_data) begin
            errors = errors + 1;
            $display("FAIL: sent %0d, got %0d", tx_data, rx_data);
        end
        #104;
    end
    if (errors == 0)
        $display("ALL PASS");
    else
        $display("%0d errors", errors);
    $finish;
end
    initial begin
        #400000 $display("TIMEOUT");
        $finish;
    end
endmodule
```

![전체 값 루프백 파형](docs/uart_loopback_all_waveform.png)

```
ALL PASS
```
