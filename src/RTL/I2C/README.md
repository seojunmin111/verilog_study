# I2C 마스터 & 슬레이브

I2C는 칩과 칩 사이에서 SCL(클럭)과 SDA(데이터) 두 가닥의 선만으로 데이터를 주고받는 통신 방식이다. 1바이트 쓰기와 읽기를 하는 마스터와 슬레이브를 설계하고, `0x00`부터 `0xFF`까지 모두 쓰고 읽어 검증했다.

## 폴더 구조

```
I2C/
├── README.md
├── rtl/
│   ├── i2c_sda.v            # 양방향 SDA (오픈 드레인)
│   ├── i2c_phase.v          # phase를 넘기는 카운터
│   ├── i2c_master.v         # 마스터 (i2c_phase 사용)
│   └── i2c_slave.v          # 검증용 슬레이브
├── tb/
│   ├── tb_i2c_sda.v         # 양방향 SDA 테스트
│   ├── tb_i2c_phase.v       # phase 카운터 테스트
│   ├── tb_i2c_no_slave.v    # 슬레이브 없이 마스터만 테스트
│   └── tb_i2c.v             # 쓰기/읽기 시퀀스 자동 검증
└── docs/                    # 파형
```

## 목차

1. [개념 정리](#1-개념-정리)
2. [양방향 SDA](#2-양방향-sda)
3. [phase를 넘기는 카운터](#3-phase를-넘기는-카운터)
4. [마스터 설계](#4-마스터-설계)
5. [슬레이브 설계](#5-슬레이브-설계)
6. [쓰기/읽기 시퀀스 검증](#6-쓰기읽기-시퀀스-검증)

---

## 1. 개념 정리

### 선 두 가닥으로 통신

데이터는 SDA 하나를 양쪽이 번갈아 사용하고, 슬레이브는 주소를 데이터로 보내서 선택한다.

### 아무도 1을 직접 밀어내지 않는다

SDA는 마스터도 슬레이브도 구동한다. 한쪽이 1(전원), 다른 쪽이 0(GND)을 동시에 밀어내면 전원과 GND가 이어져 큰 전류가 흐른다. 이것을 버스 충돌이라고 한다.

그래서 I2C 장치는 두 가지 행동만 한다.

- 0을 보낼 때: 선을 GND로 당긴다.
- 1을 보낼 때: 선에서 손을 뗀다. (하이 임피던스, `z`)

이런 출력 방식을 **오픈 드레인**이라고 한다. 모두 손을 떼면 전원에 연결된 **풀업 저항**이 선을 1로 올려 준다. 그래서 아무도 쓰지 않을 때 SDA와 SCL은 둘 다 1이다.

- 마스터가 손을 떼고 슬레이브가 당기면 SDA는 0이 된다. 슬레이브까지 손을 떼면 풀업 저항 때문에 1이 된다.
- 마스터가 1을 보내려고 손을 뗐는데 SDA가 0이면, 다른 무언가가 당기고 있는 것이다. 마스터는 이 방법으로 슬레이브의 응답을 알아챈다.
- 풀업 저항이 없으면 당기는 쪽도 올려 주는 쪽도 없어서 선이 떠 있는 상태가 된다. 시뮬레이션 파형에서는 `z`로 보인다.

### 통신의 시작과 끝: Start / Stop

데이터를 보낼 때, SDA는 SCL이 0인 동안에만 바꾼다. SCL이 1인 동안에는 값을 유지한다. 이 규칙을 일부러 어기는 것을 특별한 신호로 쓴다.

| 신호 | SCL | SDA |
|------|-----|-----|
| Start | 1 | 1 → 0 |
| Stop | 1 | 0 → 1 |

SCL이 0, SDA가 1일 때 Stop을 만들려면 먼저 SDA를 0으로 내리고, SCL을 1로 올린 다음, SDA를 1로 올린다.

비트 1 하나를 보내는 예시이다.

| 시각 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|------|---|---|---|---|---|---|---|---|---|
| SCL | 1 | 1 | 0 | 0 | 1 | 0 | 0 | 1 | 1 |
| SDA | 1 | 0 | 0 | 1 | 1 | 1 | 0 | 0 | 1 |

| 시각 | 일어난 일 |
|------|-----------|
| 0 | 대기 상태 |
| 1 | **Start** |
| 2 | SCL을 내림 |
| 3 | 보낼 비트 1을 SDA에 올려 둠 |
| 4 | 슬레이브가 1을 읽음 |
| 5 | SCL을 내림 |
| 6 | Stop을 위해 SDA를 미리 0으로 내림 |
| 7 | SCL을 올림 |
| 8 | **Stop** |

### 주소와 R/W 비트

한 버스에 슬레이브가 여러 개 있어도 선은 두 가닥뿐이다. 그래서 주소가 SPI의 CS 선을 대신한다. 마스터는 Start 직후에 상대의 주소 7비트를 보내고, 모든 슬레이브가 이것을 듣고 자기 주소와 같은 슬레이브만 응답한다.

주소 바로 뒤에는 데이터의 방향을 나타내는 R/W 비트를 붙인다.

- 0: 쓰기 (마스터 → 슬레이브)
- 1: 읽기 (슬레이브 → 마스터)

7 + 1 = 8비트, 딱 1바이트이고 최상위 비트(MSB)부터 보낸다.

| 예시 | 주소 | R/W | 보내는 8비트 |
|------|------|-----|--------------|
| `0x68`에 쓰기 | `1101000` | 0 | `11010000` (`0xD0`) |
| `0x50`에서 읽기 | `1010000` | 1 | `10100001` (`0xA1`) |

### ACK: 잘 받았다는 응답

8비트를 보낸 뒤 9번째 클럭에서 역할이 바뀐다.

- 보내는 쪽이 SDA에서 손을 뗀다.
- 받은 쪽이 SDA를 0으로 당긴다.
- SCL이 1일 때 SDA를 읽어 0이면 ACK(받음), 1이면 NACK(응답 없음)이다.

버스에 없는 주소를 보내면 아무도 당기지 않으니 풀업 저항 때문에 1, 즉 NACK이 된다. 반대로 마스터가 9번째 클럭에서 손을 떼지 않고 계속 0으로 당기고 있으면, 슬레이브가 없어도 항상 0이 읽혀 실패한 통신을 성공으로 착각한다.

### 쓰기 시퀀스

주소 `0x50`에 데이터 `0x3C`를 쓰는 과정이다.

| 순서 | 버스에 보이는 것 | SDA를 구동하는 쪽 |
|------|------------------|-------------------|
| 1 | Start | 마스터 |
| 2 | 주소 + 쓰기 = `10100000` | 마스터 |
| 3 | ACK | **슬레이브** |
| 4 | 데이터 `00111100` | 마스터 |
| 5 | ACK | **슬레이브** |
| 6 | Stop | 마스터 |

- 8비트를 보내고 1비트 응답을 받는 9클럭 묶음이 반복된다. 주소와 데이터를 모두 보내려면 9 × 2 = 18클럭이 필요하다. (Start와 Stop은 세지 않는다.)
- 순서 3에서 SDA가 1이면 NACK이다. 데이터를 보내지 말고 Stop으로 끝낸다.
- ACK는 바이트마다 한 번이고 주소도 1바이트로 센다. 데이터 3바이트를 연속으로 쓰면 ACK는 1 + 3 = 4번이다.

### FSM

| 상태 | 하는 일 |
|------|---------|
| `IDLE` | 두 선에서 손을 떼고 시작 신호를 기다림 |
| `START` | Start를 만듦 |
| `ADDR` | 주소 7비트 + R/W, 모두 8비트를 보냄 |
| `ADDR_ACK` | 주소에 대한 응답을 읽음 |
| `WRITE` | 데이터 8비트를 보냄 |
| `WRITE_ACK` | 데이터에 대한 응답을 읽음 |
| `READ` | 데이터 8비트를 읽음 |
| `READ_ACK` | NACK를 보냄 (1바이트만 읽으므로) |
| `STOP` | Stop을 만들고 `IDLE`로 돌아감 |

```
IDLE → START → ADDR → ADDR_ACK ─┬→ WRITE → WRITE_ACK ─┬→ STOP → IDLE
                                ├→ READ  → READ_ACK  ─┤
                                └─────────────────────┘
```

`ADDR_ACK`에서 다음 상태로 가는 조건이다.

| 다음 상태 | SDA | R/W |
|-----------|-----|-----|
| `WRITE` | 0 (ACK) | 0 |
| `READ` | 0 (ACK) | 1 |
| `STOP` | 1 (NACK) | 상관없음 |

- 슬레이브가 SDA를 구동하는 상태는 `ADDR_ACK`, `WRITE_ACK`, `READ` 3개이다.
- 8비트를 세야 하므로 3비트 카운터가 필요하다.

### 한 비트를 4조각으로 나누기

FSM으로 무엇을 할지 정했다면, 언제 할지도 정해야 한다. 데이터는 SCL이 0일 때 바꾸고, Start와 Stop은 SCL이 1일 때 SDA를 움직인다. 한 비트를 4조각(phase)으로 나누면 편해진다.

| phase | 0 | 1 | 2 | 3 |
|-------|---|---|---|---|
| **데이터 비트** SCL | 0 | 1 | 1 | 0 |
| **데이터 비트** SDA | 새 비트로 바꿈 | 유지 | 유지 | 유지 |
| **Start** SCL | 1 | 1 | 1 | 0 |
| **Start** SDA | 1 | 1 | **0** | 0 |
| **Stop** SCL | 0 | 1 | 1 | 1 |
| **Stop** SDA | 0 | 0 | **1** | 1 |

- Start는 phase 1에서 2로 갈 때 SCL이 1인 채로 SDA가 1 → 0이 된다. phase 3에서 SCL이 0이 되니 바로 첫 데이터 비트로 이어진다.
- 시스템 클럭이 100MHz이고 SCL이 100kHz이면 한 비트는 1000클럭, phase 하나는 250클럭이다.
- 읽을 때는 SCL이 1인 구간의 한가운데, 즉 phase 1이 끝나고 2가 시작되는 순간이 가장 안전하다.

---

## 2. 양방향 SDA

지금까지 쓰던 포트는 `input` 또는 `output`이었다. 하지만 SDA는 양쪽 모두라서 `inout`을 쓴다.

### 설계 코드

[`rtl/i2c_sda.v`](rtl/i2c_sda.v)

```verilog
module i2c_sda(
    input wire sda_low,
    output wire sda_in,
    inout wire sda
);
    assign sda = sda_low ? 1'b0 : 1'bz;
    assign sda_in = sda;
endmodule
```

`sda_low`는 SDA의 값이 아니라 당기고 있는지를 나타낸다. 1이면 0으로 당기고, 0이면 손을 뗀다.

`1'bz`를 `1'b1`로 적으면 1로 직접 밀어내는 것이 된다. 손을 떼는 것이 `1'bz`이고, 1로 올리는 일은 풀업 저항이 한다.

### 테스트벤치

[`tb/tb_i2c_sda.v`](tb/tb_i2c_sda.v)

```verilog
`timescale 1ns/1ps
module tb_i2c_sda;
    reg m_low;
    reg s_low;
    wire m_in;
    wire s_in;
    wire sda;

    pullup (sda);

    i2c_sda master (.sda_low(m_low), .sda_in(m_in), .sda(sda));
    i2c_sda slave (.sda_low(s_low), .sda_in(s_in), .sda(sda));

    initial begin
        $monitor("%0t m_low=%b s_low=%b sda=%b", $time, m_low, s_low, sda);
        m_low = 0; s_low = 0; #10;
        m_low = 1; s_low = 0; #10;
        m_low = 0; s_low = 1; #10;
        m_low = 1; s_low = 1; #10;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![양방향 SDA 파형](docs/i2c_sda_waveform.png)

| 시간 | `m_low` | `s_low` | `sda` | 의미 |
|------|---------|---------|-------|------|
| 0~10 ns | 0 | 0 | **1** | 둘 다 손을 뗌 → 풀업이 1로 올림 |
| 10~20 ns | 1 | 0 | 0 | 마스터가 당김 |
| 20~30 ns | 0 | 1 | 0 | 슬레이브가 당김 |
| 30 ns~ | 1 | 1 | 0 | 둘 다 당김, 충돌 없음 |

`1'bz`를 `1'b1`로 바꾸면 이렇게 된다.

![버스 충돌 파형](docs/i2c_sda_conflict_waveform.png)

한쪽은 0, 다른 쪽은 1을 밀어내는 10~30 ns에서 버스 충돌이 일어난 모습(빨간색)을 볼 수 있다.

---

## 3. phase를 넘기는 카운터

한 비트를 phase 4개로 나누었고, 100MHz에서는 phase 하나가 250클럭이었다. 이것을 회로로 만든다.

### 설계 코드

[`rtl/i2c_phase.v`](rtl/i2c_phase.v)

```verilog
module i2c_phase #(
    parameter DIV = 250
)(
    input wire clk,
    input wire rst_n,
    input wire en,
    output wire tick,
    output reg [1:0] phase
);
    reg [$clog2(DIV)-1:0] cnt;

    assign tick = en && (cnt == DIV - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            phase <= 0;
        end
        else if (!en) begin
            cnt <= 0;
            phase <= 0;
        end
        else if (tick) begin
            cnt <= 0;
            phase <= phase + 1'b1;
        end
        else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule
```

- `cnt`: 시스템 클럭을 센다.
- `tick`: phase 하나가 끝나는 순간, 딱 한 클럭 동안 1이 된다.
- `phase`: `tick`마다 1씩 늘어난다.

### 테스트벤치

[`tb/tb_i2c_phase.v`](tb/tb_i2c_phase.v)

```verilog
`timescale 1ns/1ps
module tb_i2c_phase;
    reg clk;
    reg rst_n;
    reg en;
    wire [1:0] phase;

    i2c_phase #(.DIV(4)) dut (.clk(clk), .rst_n(rst_n), .en(en), .tick(tick), .phase(phase));

    wire bit_done = tick && (phase == 2'd3);
    wire scl_bit = (phase == 2'd1) || (phase == 2'd2);

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        en = 0;
        #22 rst_n = 1;
        @(negedge clk) en = 1;
        repeat (40) @(negedge clk);
        en = 0;
        #50 $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![phase 카운터 파형](docs/i2c_phase_waveform.png)

- phase 하나는 40 ns이다. `DIV`가 4이고 클럭 주기가 10 ns이니 4 × 10 = 40 ns이다. 파형에서 phase 1은 65 ns에서 105 ns까지이다.
- `bit_done` 간격은 160 ns이다. 175 ns와 335 ns에서 떴고, phase 4개 × 40 ns와 같다.
- 쉬는 동안 SCL은 풀업 저항 때문에 1이어야 한다. 그런데 파형에서는 `en`이 0일 때 `scl_bit`가 0이다. 그래서 마스터에서는 상태에 따라 SCL을 따로 만든다.

---

## 4. 마스터 설계

### 상태에 따라 SCL과 SDA 만들기

`scl_low`와 `sda_low`가 1이면 그 선을 0으로 당긴다.

| 상태 | SCL (phase 0~3) | SDA (phase 0~3) |
|------|-----------------|-----------------|
| `IDLE` | 1 1 1 1 | 1 1 1 1 |
| `START` | 1 1 1 0 | 1 1 0 0 |
| `STOP` | 0 1 1 1 | 0 0 1 1 |
| 나머지 | 0 1 1 0 | 상태마다 다름 |

SDA의 `default`에는 `IDLE`, `ADDR_ACK`, `WRITE_ACK`, `READ`, `READ_ACK`가 들어간다. `READ_ACK`는 마스터가 응답하는 상태인데도 손을 떼야 NACK를 보낸다.

### 상태 이동

이동은 모두 한 비트가 끝나는 순간(`bit_done`)에 일어난다. `ack_in`은 ACK 자리에서 읽어 둔 SDA 값이고, `rw_r`은 0이면 쓰기, 1이면 읽기이다.

### 설계 코드

[`rtl/i2c_master.v`](rtl/i2c_master.v)

```verilog
`timescale 1ns/1ps
// 1바이트 쓰기 / 1바이트 읽기 I2C 마스터 (i2c_phase.v 필요)
module i2c_master #(
    parameter DIV = 250                // phase 하나의 클럭 수 (100 MHz -> SCL 100 kHz)
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,           // IDLE에서 1이면 통신 시작
    input  wire       rw,              // 0: 쓰기, 1: 읽기
    input  wire [6:0] addr,
    input  wire [7:0] wdata,
    output wire [7:0] rdata,
    output wire       busy,
    output reg        ack_error,       // NACK를 받으면 1
    inout  wire       scl,
    inout  wire       sda
);
    localparam IDLE      = 4'd0,
               START     = 4'd1,
               ADDR      = 4'd2,
               ADDR_ACK  = 4'd3,
               WRITE     = 4'd4,
               WRITE_ACK = 4'd5,
               READ      = 4'd6,
               READ_ACK  = 4'd7,
               STOP      = 4'd8;

    reg  [3:0] state;
    reg  [2:0] bit_cnt;
    reg  [7:0] tx_shift, rx_shift, wdata_r;
    reg        rw_r, ack_in;
    reg        scl_low, sda_low;
    wire       tick;
    wire [1:0] phase;

    assign busy  = (state != IDLE);
    assign rdata = rx_shift;

    // ---------- 6단계-2: phase ----------
    i2c_phase #(.DIV(DIV)) u_phase (
        .clk(clk), .rst_n(rst_n), .en(busy), .tick(tick), .phase(phase)
    );

    wire bit_done = tick && (phase == 2'd3);   // 한 비트의 끝
    wire sample   = tick && (phase == 2'd1);   // SCL이 1인 구간의 한가운데
    wire tx_bit   = tx_shift[7];

    // ---------- 6단계-1: 오픈 드레인 ----------
    assign scl = scl_low ? 1'b0 : 1'bz;
    assign sda = sda_low ? 1'b0 : 1'bz;
    wire   sda_in = sda;

    // ---------- 6단계-3: 상태에 따른 SCL, SDA ----------
    always @(*) begin
        case (state)
            IDLE:    scl_low = 1'b0;
            START:   scl_low = (phase == 2'd3);
            STOP:    scl_low = (phase == 2'd0);
            default: scl_low = (phase == 2'd0) || (phase == 2'd3);
        endcase
    end

    always @(*) begin
        case (state)
            START:       sda_low = (phase >= 2'd2);
            STOP:        sda_low = (phase <= 2'd1);
            ADDR, WRITE: sda_low = ~tx_bit;
            default:     sda_low = 1'b0;       // 손을 뗌
        endcase
    end

    // ---------- 6단계-4: 상태 이동 ----------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= IDLE;
            bit_cnt <= 3'd0;
        end else if (state == IDLE) begin
            bit_cnt <= 3'd0;
            if (start) state <= START;
        end else if (bit_done) begin
            case (state)
                START: state <= ADDR;

                ADDR, WRITE, READ:
                    if (bit_cnt == 3'd7) begin
                        bit_cnt <= 3'd0;
                        if      (state == ADDR)  state <= ADDR_ACK;
                        else if (state == WRITE) state <= WRITE_ACK;
                        else                     state <= READ_ACK;
                    end else
                        bit_cnt <= bit_cnt + 1'b1;

                ADDR_ACK:
                    if      (ack_in) state <= STOP;    // NACK
                    else if (rw_r)   state <= READ;
                    else             state <= WRITE;

                WRITE_ACK, READ_ACK: state <= STOP;
                STOP:                state <= IDLE;
                default:             state <= IDLE;
            endcase
        end
    end

    // ---------- 6단계-5: 시프트 레지스터 ----------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_shift  <= 8'd0;
            rx_shift  <= 8'd0;
            wdata_r   <= 8'd0;
            rw_r      <= 1'b0;
            ack_in    <= 1'b1;
            ack_error <= 1'b0;
        end else if (state == IDLE) begin
            if (start) begin
                tx_shift  <= {addr, rw};
                wdata_r   <= wdata;
                rw_r      <= rw;
                ack_error <= 1'b0;
            end
        end else begin
            if (sample) begin
                if (state == READ)
                    rx_shift <= {rx_shift[6:0], sda_in};
                if (state == ADDR_ACK || state == WRITE_ACK) begin
                    ack_in <= sda_in;
                    if (sda_in) ack_error <= 1'b1;
                end
            end
            if (bit_done) begin
                if (state == ADDR || state == WRITE)
                    tx_shift <= {tx_shift[6:0], 1'b0};
                if (state == ADDR_ACK)
                    tx_shift <= wdata_r;
            end
        end
    end
endmodule
```

### 테스트벤치 (슬레이브 없음)

[`tb/tb_i2c_no_slave.v`](tb/tb_i2c_no_slave.v)

```verilog
`timescale 1ns/1ps
// 슬레이브 없이 마스터만 실행: 주소를 보내고 NACK를 받아 Stop으로 끝나야 한다.
module tb_i2c_no_slave;
    reg        clk, rst_n, start, rw;
    reg  [6:0] addr;
    reg  [7:0] wdata;
    wire [7:0] rdata;
    wire       busy, ack_error;
    wire       scl, sda;

    pullup (scl);
    pullup (sda);

    i2c_master #(.DIV(4)) dut (
        .clk(clk), .rst_n(rst_n), .start(start), .rw(rw),
        .addr(addr), .wdata(wdata), .rdata(rdata),
        .busy(busy), .ack_error(ack_error), .scl(scl), .sda(sda)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0; start = 0; rw = 0; addr = 7'h50; wdata = 8'h3C;
        #22 rst_n = 1;
        @(negedge clk) start = 1;
        @(negedge clk) start = 0;
        wait (!busy);
        #100;
        $display("ack_error = %b", ack_error);
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![슬레이브 없는 마스터 파형](docs/i2c_no_slave_waveform.png)

주소 `10100000`을 보냈지만 응답할 슬레이브가 없어서 9번째 클럭의 SDA가 1이다. 마스터는 NACK로 읽고 `ack_error`를 1로 만든 뒤, 데이터를 보내지 않고 Stop으로 끝낸다.

---

## 5. 슬레이브 설계

### 선을 지켜보다가 알아채기

마스터는 SCL을 직접 만드니 "언제"를 스스로 알았다. 하지만 슬레이브는 두 선을 지켜보다가 알아채야 한다. SCL과 SDA의 예전 값(`_old`)과 지금 값(`_now`)을 비교하면 네 가지 사건을 모두 찾을 수 있다.

| 사건 | SCL | SDA |
|------|-----|-----|
| `scl_rise` | 0 → 1 | - |
| `scl_fall` | 1 → 0 | - |
| `start_det` | 계속 1 | 1 → 0 |
| `stop_det` | 계속 1 | 0 → 1 |

### 주소를 확인하고 ACK 보내기

규칙은 두 가지이다. **`scl_rise`에서 읽고, `scl_fall`에서 SDA를 바꾼다.** ACK를 보내려고 SDA를 당기는 것도 `scl_fall`일 때 시작해야 한다. SCL이 1일 때 당기면 Start와 구분되지 않아 통신이 깨진다.

- `shift`: 받은 비트를 모으는 8비트 시프트 레지스터
- `cnt`: 받은 비트 수 (8까지 세야 해서 4비트)
- `MY_ADDR`: 이 슬레이브의 주소 7비트

`S_ADDR_ACK`에서 `S_WRITE`로 갈 때는 ACK를 보내느라 당기고 있던 SDA를 놓아 줘야 한다.

주소가 다를 때 NACK를 보내는 코드는 따로 없다. 아무도 SDA를 당기지 않으니 풀업이 1로 올리고, 그 1을 마스터가 읽으면 NACK가 된다.

### 데이터 주고받기

`mem`은 슬레이브의 1바이트 저장 공간이다. 쓰기면 여기에 저장하고, 읽기면 여기서 꺼내 보낸다.

`S_READ`에서 `mem[7 - cnt]`가 아니라 `~mem[7 - cnt]`인 이유는, `sda_low`가 SDA 값이 아니라 선을 0으로 당길지 결정하는 신호이기 때문이다.

### 설계 코드

[`rtl/i2c_slave.v`](rtl/i2c_slave.v)

```verilog
`timescale 1ns/1ps
// 1바이트 메모리를 가진 검증용 I2C 슬레이브
module i2c_slave #(
    parameter [6:0] MY_ADDR = 7'h50
)(
    input  wire       clk,
    input  wire       rst_n,
    output reg  [7:0] mem,             // 마지막으로 저장한 데이터
    inout  wire       scl,
    inout  wire       sda
);
    localparam S_IDLE      = 3'd0,
               S_ADDR      = 3'd1,
               S_ADDR_ACK  = 3'd2,
               S_WRITE     = 3'd3,
               S_WRITE_ACK = 3'd4,
               S_READ      = 3'd5,
               S_READ_ACK  = 3'd6;

    reg [2:0] state;
    reg [3:0] cnt;
    reg [7:0] shift;
    reg       sda_low;

    assign scl = 1'bz;                 // SCL은 절대 당기지 않음
    assign sda = sda_low ? 1'b0 : 1'bz;

    // ---------- 동기화와 엣지 감지 ----------
    reg scl_meta, scl_now, scl_old;
    reg sda_meta, sda_now, sda_old;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            {scl_meta, scl_now, scl_old} <= 3'b111;
            {sda_meta, sda_now, sda_old} <= 3'b111;
        end else begin
            scl_meta <= scl;  scl_now <= scl_meta;  scl_old <= scl_now;
            sda_meta <= sda;  sda_now <= sda_meta;  sda_old <= sda_now;
        end
    end

    wire scl_rise  = !scl_old &&  scl_now;
    wire scl_fall  =  scl_old && !scl_now;
    wire start_det =  scl_old &&  scl_now &&  sda_old && !sda_now;
    wire stop_det  =  scl_old &&  scl_now && !sda_old &&  sda_now;

    // ---------- FSM ----------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= S_IDLE;
            cnt     <= 4'd0;
            shift   <= 8'd0;
            mem     <= 8'd0;
            sda_low <= 1'b0;
        end else if (start_det) begin
            state   <= S_ADDR;
            cnt     <= 4'd0;
            sda_low <= 1'b0;
        end else if (stop_det) begin
            state   <= S_IDLE;
            sda_low <= 1'b0;
        end else if (scl_rise) begin
            if (state == S_ADDR || state == S_WRITE) begin
                shift <= {shift[6:0], sda_now};
                cnt   <= cnt + 1'b1;
            end else if (state == S_READ)
                cnt   <= cnt + 1'b1;
        end else if (scl_fall) begin
            case (state)
                S_ADDR:
                    if (cnt == 4'd8) begin
                        if (shift[7:1] == MY_ADDR) begin
                            sda_low <= 1'b1;            // ACK
                            state   <= S_ADDR_ACK;
                        end else
                            state   <= S_IDLE;
                    end

                S_ADDR_ACK: begin
                    cnt <= 4'd0;
                    if (shift[0]) begin
                        sda_low <= ~mem[7];             // 첫 데이터 비트
                        state   <= S_READ;
                    end else begin
                        sda_low <= 1'b0;                // 손을 뗌
                        state   <= S_WRITE;
                    end
                end

                S_WRITE:
                    if (cnt == 4'd8) begin
                        mem     <= shift;
                        sda_low <= 1'b1;                // ACK
                        state   <= S_WRITE_ACK;
                    end

                S_WRITE_ACK: begin
                    sda_low <= 1'b0;
                    state   <= S_IDLE;
                end

                S_READ:
                    if (cnt == 4'd8) begin
                        sda_low <= 1'b0;                // 마스터의 응답을 위해 손을 뗌
                        state   <= S_READ_ACK;
                    end else
                        sda_low <= ~mem[7 - cnt];

                S_READ_ACK: state <= S_IDLE;
                default:    state <= S_IDLE;
            endcase
        end
    end
endmodule
```

---

## 6. 쓰기/읽기 시퀀스 검증

마스터와 슬레이브를 연결해 네 가지를 자동으로 확인한다.

1. `0x3C`를 쓰고 읽기
2. 없는 주소에 쓰기 (NACK, `mem`은 그대로)
3. 없는 주소에서 읽기 (NACK)
4. `0x00`부터 `0xFF`까지 모두 쓰고 읽기

### 테스트벤치

[`tb/tb_i2c.v`](tb/tb_i2c.v)

```verilog
`timescale 1ns/1ps
// 쓰기/읽기 시퀀스 자동 검증
module tb_i2c;
    reg        clk, rst_n, start, rw;
    reg  [6:0] addr;
    reg  [7:0] wdata;
    wire [7:0] rdata, mem;
    wire       busy, ack_error;
    wire       scl, sda;
    integer    i, errors;

    pullup (scl);
    pullup (sda);

    i2c_master #(.DIV(4)) master (
        .clk(clk), .rst_n(rst_n), .start(start), .rw(rw),
        .addr(addr), .wdata(wdata), .rdata(rdata),
        .busy(busy), .ack_error(ack_error), .scl(scl), .sda(sda)
    );

    i2c_slave #(.MY_ADDR(7'h50)) slave (
        .clk(clk), .rst_n(rst_n), .mem(mem), .scl(scl), .sda(sda)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // 통신 한 번: 시작시키고 끝날 때까지 기다린다
    task transfer(input [6:0] a, input r, input [7:0] d);
        begin
            @(negedge clk);
            addr = a; rw = r; wdata = d; start = 1;
            @(negedge clk) start = 0;
            wait (!busy);
            repeat (10) @(negedge clk);
        end
    endtask

    // d를 쓰고, 다시 읽어서 비교한다
    task check_write_read(input [7:0] d);
        begin
            transfer(7'h50, 1'b0, d);
            if (ack_error !== 1'b0 || mem !== d) begin
                errors = errors + 1;
                $display("FAIL write: d=%h mem=%h ack_error=%b", d, mem, ack_error);
            end

            transfer(7'h50, 1'b1, 8'h00);
            if (ack_error !== 1'b0 || rdata !== d) begin
                errors = errors + 1;
                $display("FAIL read: d=%h rdata=%h ack_error=%b", d, rdata, ack_error);
            end
        end
    endtask

    initial begin
        errors = 0;
        rst_n = 0; start = 0; rw = 0; addr = 0; wdata = 0;
        #22 rst_n = 1;

        // 1) 0x3C를 쓰고 읽기 (파형으로 볼 부분)
        check_write_read(8'h3C);

        // 2) 없는 주소에 쓰기: NACK가 나오고 mem은 그대로여야 한다
        transfer(7'h51, 1'b0, 8'hFF);
        if (ack_error !== 1'b1 || mem !== 8'h3C) begin
            errors = errors + 1;
            $display("FAIL wrong address: mem=%h ack_error=%b", mem, ack_error);
        end

        // 3) 없는 주소에서 읽기: 역시 NACK가 나와야 한다
        transfer(7'h51, 1'b1, 8'h00);
        if (ack_error !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL wrong address read: ack_error=%b", ack_error);
        end

        // 4) 0x00부터 0xFF까지 모두 쓰고 읽기
        for (i = 0; i < 256; i = i + 1)
            check_write_read(i[7:0]);

        if (errors == 0) $display("ALL PASS");
        else             $display("%0d errors", errors);
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![I2C 쓰기/읽기 전체 파형](docs/i2c_waveform.png)

`errors`가 끝까지 0이므로 모두 통과했다. 맨 앞의 `0x3C` 쓰기와 읽기를 시간 순서로 보면 다음과 같다.

**쓰기: `0x50`에 `0x3C` (0.1~3.2 us)**

| 시각 | SDA | 구동 | 의미 |
|------|-----|------|------|
| 0.115 us | 1 → 0 | 마스터 | **Start** |
| 클럭 1~8 | `10100000` | 마스터 | 주소 `0x50` + 쓰기(0) |
| 클럭 9 (1.555 us) | **0** | **슬레이브** | ACK: "제 주소예요" |
| 클럭 10~17 | `00111100` | 마스터 | 데이터 `0x3C` |
| 클럭 18 (2.995 us) | **0** | **슬레이브** | ACK: "저장했어요" |
| 3.155 us | 0 → 1 | 마스터 | **Stop** |

**읽기: `0x50`에서 `0x3C` (3.4~6.5 us)**

| 시각 | SDA | 구동 | 의미 |
|------|-----|------|------|
| 3.425 us | 1 → 0 | 마스터 | **Start** |
| 클럭 1~8 | `10100001` | 마스터 | 주소 `0x50` + 읽기(1) |
| 클럭 9 (4.865 us) | **0** | **슬레이브** | ACK |
| 클럭 10~17 | `00111100` | **슬레이브** | 저장해 둔 `0x3C`를 보냄 |
| 클럭 18 (6.305 us) | **1** | 아무도 안 당김 | **NACK**: 마스터의 "그만" |
| 6.465 us | 0 → 1 | 마스터 | **Stop** |
