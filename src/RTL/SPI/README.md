# SPI 마스터 & 슬레이브 (Mode 0)

SPI는 마스터가 클럭을 보내고, 그 박자에 맞춰 마스터와 슬레이브가 데이터를 1비트씩 동시에 주고받는 직렬 통신이다.

## 폴더 구조

```
SPI/
├── README.md
├── rtl/
│   ├── sclk_gen.v        # SCLK 생성기
│   ├── spi_maste.v       # 마스터 (모듈 이름: spi_master)
│   └── spi_slave.v       # 슬레이브
├── tb/
│   ├── tb_sclk_gen.v     # SCLK 생성기 테스트
│   ├── tb_spi_maste.v    # 마스터 루프백 테스트
│   └── tb_spi.v          # 마스터-슬레이브 연결 테스트
└── docs/                 # 파형, 회로도
```

## 목차

1. [개념 정리](#1-개념-정리)
2. [SCLK 생성기](#2-sclk-생성기)
3. [마스터 설계](#3-마스터-설계)
4. [슬레이브 설계](#4-슬레이브-설계)
5. [마스터와 슬레이브 연결](#5-마스터와-슬레이브-연결)

---

## 1. 개념 정리

### 신호 4개

| 신호 | 역할 |
|------|------|
| `SCLK` | 마스터가 만드는 클럭 |
| `CS_N` | 슬레이브 선택 (0일 때 활성화) |
| `MOSI` | 마스터 → 슬레이브 데이터 |
| `MISO` | 슬레이브 → 마스터 데이터 |

SPI는 데이터 교환이다. 양쪽의 시프트 레지스터가 고리처럼 연결되어 있다.

```
        +----------- MOSI ----------->+
        |                             |
  [ Master 8bit ]               [ Slave 8bit ]
        |                             |
        +<---------- MISO ------------+
```

한 클럭에 한 비트씩 서로 주고받으므로, 8클럭이 지나면 두 레지스터의 값이 통째로 바뀐다. 그래서 송신과 수신은 항상 동시에 일어난다.

### Mode 0의 규칙 (CPOL = 0, CPHA = 0)

- CPOL = 0 → 쉬는 동안 SCLK는 0이다.
- CPHA = 0 → 첫 번째 엣지에서 샘플링. 상승 엣지에서 읽고 하강 엣지에서 다음 비트로 바꾼다.

```
CS_N  --\___________________________________/--
SCLK  ______/---\___/---\___/---\___/---\______
MOSI  ..X  B3   X  B2   X  B1   X  B0   X......
읽기        ^       ^       ^       ^
바꾸기          v       v       v
```

4비트의 모습이다.

### setup / hold

- setup은 엣지 전에 안정되어야 하는 시간
- hold는 엣지 후에도 유지되어야 하는 시간

하강 엣지에서 바꾸고 상승 엣지에서 읽으면, 데이터가 안정될 시간이 SCLK 반 주기만큼 생긴다.

### CS_N

처음 시작할 때 시작을 알리는 무언가가 필요하다. UART에 시작 비트가 있던 것처럼, SPI는 CS_N이 떨어질 때 첫 비트를 바로 내보내고 나머지 7비트는 하강 엣지마다 바꾼다.

### 하강 엣지

첫 비트는 CS_N이 떨어질 때 이미 나온다. SCLK가 0으로 돌아가야 하니 8번째 하강 엣지도 생기지만, 그때는 바꿀 비트가 없다. 그래서 **상승 8번(읽기), 비트 교체 7번**을 카운터로 다룬다.

---

## 2. SCLK 생성기

시스템 클럭 100MHz로 SCLK 10MHz를 만든다. SCLK 한 주기는 clk 10개이므로, clk 5개마다 SCLK를 뒤집으면 된다.

이때 마스터 안에서는 `always @(posedge sclk)`를 쓰지 않는다. 모든 회로를 clk 하나로 움직이고, 지금 SCLK가 바뀐다는 것은 1클럭짜리 펄스(tick)로 알린다. 클럭이 여러 개가 되면 타이밍을 맞추기 어렵기 때문이다.

- `rise_tick` → 이번 clk 엣지에 SCLK가 0 → 1이 됨 (읽을 때)
- `fall_tick` → 이번 clk 엣지에 SCLK가 1 → 0이 됨 (바꿀 때)

### 설계 코드

[`rtl/sclk_gen.v`](rtl/sclk_gen.v)

```verilog
module sclk_gen #(
    parameter HALF_DIV = 5
)(
    input wire clk,
    input wire rst_n,
    input wire en,
    output reg sclk,
    output wire rise_tick,
    output wire fall_tick
);
    reg [7:0] cnt;

    wire half_done = (cnt == HALF_DIV - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            sclk <= 0;
        end
        else if (!en) begin
            cnt <= 0;
            sclk <= 0;
        end
        else if (half_done) begin
            cnt <= 0;
            sclk <= ~sclk;
        end
        else begin 
            cnt <= cnt + 1;
        end
    end

    assign rise_tick = en && half_done && (sclk == 0);
    assign fall_tick = en && half_done && (sclk == 1);
endmodule
```

### 테스트벤치

[`tb/tb_sclk_gen.v`](tb/tb_sclk_gen.v)

```verilog
`timescale 1ns/1ps

module tb_sclk_gen;
    reg clk = 0;
    reg rst_n = 0;
    reg en = 0;
    wire sclk;
    wire rise_tick;
    wire fall_tick;

    sclk_gen #(.HALF_DIV(5)) dut (.clk(clk), .rst_n(rst_n), .en(en), 
                                  .sclk(sclk), .rise_tick(rise_tick), .fall_tick(fall_tick));
    
    always #5 clk = ~clk;

    always @(posedge sclk) $display("%0d ns: SCLK up", $time);
    always @(negedge sclk) $display("%0d ns: SCLK down", $time);

    initial begin
        $dumpfile("sclk.vcd");
        $dumpvars(0, tb_sclk_gen);
        repeat (2) @(negedge clk);
        rst_n=1;
        @(negedge clk);
        en = 1;
        repeat (30) @(negedge clk);
        en = 0;
        repeat (5) @(negedge clk);
        $finish;
    end
endmodule
```

`initial` 부분을 분석해 보면,

- `@(negedge clk)`은 기다리기이다. clk가 1 → 0으로 떨어질 때까지 멈췄다가 다음 줄로 간다.
- `repeat (N) 문장`은 문장을 N번 반복하라는 뜻이다. `repeat (2) @(negedge clk)` ⇒ 하강 엣지를 2번 기다려라.
- `$dumpfile` → 파형을 이 파일에 저장
- `$dumpvars(0, tb_sclk_gen)` → 이 모듈과 그 아래 모든 신호를 기록

### 시뮬레이션 결과 (Vivado)

![SCLK 생성기 파형](docs/sclk_gen_waveform.png)

| 시간(ns) | 일어난 일 |
|----------|-----------|
| 20 | 리셋이 해제된다 |
| 30 | `en` = 1로 카운트가 시작된다 |
| 65 ~ 75 | `rise_tick`이 1이다 |
| 75 | `rise_tick`이 꺼지는 동시에 `sclk`가 상승한다 |
| 115 ~ 125 | `fall_tick`이 1이다 |
| 125 | `fall_tick`이 꺼지는 동시에 `sclk`가 하강한다 |

### 회로도

![SCLK 생성기 회로도](docs/sclk_gen_schematic.png)

---

## 3. 마스터 설계

tick을 신호 삼아 데이터를 주고받는 마스터이다.

- `rise_tick`이 뜨면 MISO를 읽는다.
- `fall_tick`이 뜨면 MOSI를 다음 비트로 바꾼다.

### 상태도

```
        start=1            8비트 끝
IDLE ------------> TRANSFER ------------> DONE
  ^                                         |
  +------------- 1클럭 뒤 ------------------+
```

| 상태 | `cs_n` | `en` | 하는 일 |
|------|--------|------|---------|
| IDLE | 1 | 0 | `start`가 올 때까지 쉰다 |
| TRANSFER | 0 | 1 | 슬레이브를 선택하고 SCLK를 움직여 8비트를 주고받는다 |
| DONE | 1 | 0 | 슬레이브 선택을 풀고, 끝났다는 신호를 1클럭 동안 보낸다 |

`cs_n`은 0일 때 선택을 하고, `en`이 1일 때 `sclk`가 움직인다.

### 마스터에 필요한 레지스터

| 이름 | 역할 |
|------|------|
| `state` | 지금 상태 (IDLE / TRANSFER / DONE) |
| `tx_shift` | 보낼 데이터. 맨 왼쪽 비트가 MOSI로 나간다 |
| `rx_shift` | 받은 데이터. 오른쪽으로 새 비트가 들어온다 |
| `bit_cnt` | 몇 번째 비트인지 (0~7) |

여기서 `rx_shift`를 예시로 보면 `rx_shift <= {rx_shift[6:0], 새 비트};` 이런 식으로 적는다. 이러면 `1010_0101` → `010_0101 + 새 비트`가 된다.

### 설계 코드

[`rtl/spi_maste.v`](rtl/spi_maste.v)

```verilog
module spi_master #(
    parameter HALF_DIV = 5
)(
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [7:0] tx_data,
    output wire [7:0] rx_data,
    output wire done,
    output wire sclk,
    output wire cs_n,
    output wire mosi,
    input wire miso
);
    localparam IDLE = 2'd0, TRANSFER = 2'd1, DONE = 2'd2;

    reg [1:0] state;
    reg [7:0] tx_shift;
    reg [7:0] rx_shift;
    reg [2:0] bit_cnt;
    wire rise_tick;
    wire fall_tick;

    wire en = (state == TRANSFER);

    sclk_gen #(.HALF_DIV(HALF_DIV)) u_sclk(.clk(clk), .rst_n(rst_n), .en(en), .sclk(sclk),
                                           .rise_tick(rise_tick), .fall_tick(fall_tick));
    assign cs_n = !(state == TRANSFER);
    assign done = (state == DONE);
    assign rx_data = rx_shift;
    assign mosi = tx_shift[7];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            tx_shift <= 0;
            rx_shift <= 0;
            bit_cnt <= 0;
        end
        else begin
            case (state)
                IDLE: if (start) begin
                    tx_shift <= tx_data;
                    bit_cnt <= 0;
                    state <= TRANSFER;
                end

                TRANSFER: begin
                    if (rise_tick)
                        rx_shift <= {rx_shift[6:0], miso};
                    if (fall_tick) begin
                        if(bit_cnt == 7)
                            state <= DONE;
                        else begin 
                            tx_shift <= {tx_shift[6:0], 1'b0};
                            bit_cnt <= bit_cnt + 1;
                        end
                    end
                end

                DONE: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
```

### 테스트벤치 (루프백)

[`tb/tb_spi_maste.v`](tb/tb_spi_maste.v)

`miso` 자리에 `mosi`를 연결해서, 보낸 값이 그대로 돌아오는지 확인한다.

```verilog
`timescale 1ns/1ps
module tb_spi_master;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg [7:0] tx_data = 8'h00;
    wire [7:0] rx_data;
    wire done;
    wire sclk;
    wire cs_n;
    wire mosi;

    spi_master #(.HALF_DIV(5)) dut(.clk(clk), .rst_n(rst_n), .start(start), .tx_data(tx_data),
                                   .rx_data(rx_data), .done(done), .sclk(sclk), .cs_n(cs_n),
                                   .mosi(mosi), .miso(mosi));
    always #5 clk = ~clk;

    always @(posedge sclk ) $display("%0d ns: MOSI = %b", $time, mosi);
    initial begin  
        repeat (2) @(negedge clk);
        rst_n = 1;
        @(negedge clk);
        tx_data = 8'hA5;
        start = 1;
        @(negedge clk);
        start = 0;

        @(posedge done);
        $display("%0d ns: done, rx_data = %h", $time, rx_data);

        repeat (5) @(negedge clk);
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![마스터 파형](docs/spi_master_waveform.png)

- 첫 비트에서 35ns에 `cs_n`이 떨어지는 순간 `mosi`도 1이 된다.
- `mosi`가 바뀌는 때는 135ns, 235ns… 등 모두 `sclk` 하강 엣지이다.
- `rx_data`가 바뀌는 때는 85ns, 185ns… 등 모두 `sclk` 상승 엣지이다.
- 끝에서는 835ns로, 8번째 하강에서 `cs_n`이 1이 되고 `done`이 1클럭 생긴다.

### 회로도

![마스터 회로도](docs/spi_master_schematic.png)

---

## 4. 슬레이브 설계

슬레이브도 동일하게 상승에서 읽고 하강에서 바꾸는 규칙은 같다. 하지만 마스터와는 큰 차이점이 하나 있다.

- 마스터는 SCLK를 직접 만드니 언제 바뀔지 미리 안다. (`rise_tick`)
- 슬레이브에게는 SCLK가 밖에서 들어오는 신호라, 바뀐 것을 스스로 알아채야 한다.

### 방법: 과거 값을 기억해 비교하기

`sclk`를 clk마다 3비트 레지스터에 밀어 넣는다.

```verilog
reg [2:0] sclk_d;
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) sclk_d <= 3'b000;
    else        sclk_d <= {sclk_d[1:0], sclk};
end
```

새 값은 오른쪽으로 들어오니, 번호가 클수록 오래된 값이다.

```
sclk → [0] → [1] → [2]
      최신   조금 전  더 전
```

엣지는 `[1]`과 `[2]`를 비교해서 찾는다. `[0]`을 쓰지 않는 이유는, 외부 신호가 clk 엣지와 겹쳐 바뀌면 첫 플립플롭의 값이 잠시 불안정할 수 있기 때문이다. 한 번 더 거치면 안정된 값을 얻을 가능성이 매우 높아진다. 이것을 **2단 동기화**라고 한다.

### 설계 코드

[`rtl/spi_slave.v`](rtl/spi_slave.v)

```verilog
`timescale 1ns/1ps
module spi_slave (
    input  wire clk,
    input  wire rst_n,
    input  wire [7:0] tx_data,    // 마스터에게 보낼 값
    output wire [7:0] rx_data,    // 마스터에게서 받은 값
    output reg done,       // 1클럭 펄스: 8비트 수신 완료
    input  wire sclk,
    input  wire cs_n,
    input  wire mosi,
    output wire miso
);
    reg [2:0] sclk_d, cs_d;
    reg [1:0] mosi_d;
    reg [7:0] tx_shift, rx_shift;
    reg [2:0] bit_cnt;

    // 밖에서 온 신호를 동기화
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_d <= 3'b000;
            cs_d   <= 3'b111;         // 쉬는 값이 1
            mosi_d <= 2'b00;
        end else begin
            sclk_d <= {sclk_d[1:0], sclk};
            cs_d   <= {cs_d[1:0], cs_n};
            mosi_d <= {mosi_d[0], mosi};
        end
    end

    // 엣지 검출: [2]는 예전 값, [1]은 지금 값
    wire sclk_rise = (sclk_d[2] == 0) && (sclk_d[1] == 1);
    wire sclk_fall = (sclk_d[2] == 1) && (sclk_d[1] == 0);
    wire cs_fall   = (cs_d[2] == 1) && (cs_d[1] == 0);        // ①
    wire selected  = (cs_d[1] == 0);

    assign miso    = tx_shift[7];                             // ②
    assign rx_data = rx_shift;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_shift <= 0;
            rx_shift <= 0;
            bit_cnt  <= 0;
            done     <= 0;
        end else begin
            done <= 0;                         // 평소에는 0
            if (cs_fall) begin                 // 전송 시작
                tx_shift <= tx_data;
                bit_cnt  <= 0;
            end else if (selected) begin
                if (sclk_rise) begin           // 읽기
                    rx_shift <= {rx_shift[6:0], mosi_d[1]};   // ③
                    bit_cnt  <= bit_cnt + 1;
                    if (bit_cnt == 7) done <= 1;
                end
                if (sclk_fall)                 // 바꾸기
                    tx_shift <= {tx_shift[6:0], 1'b0};        // ④
            end
        end
    end
endmodule
```

---

## 5. 마스터와 슬레이브 연결

루프백에서는 `miso` 자리에 `mosi`를 넣었었다. 이제는 슬레이브가 있기 때문에 그 자리에 슬레이브를 넣어 준다.

### 테스트벤치

[`tb/tb_spi.v`](tb/tb_spi.v)

```verilog
`timescale 1ns/1ps
module tb_spi;
    reg clk = 0;
    reg rst_n = 0; 
    reg start = 0;
    reg  [7:0] m_tx = 8'h00;
    reg [7:0] s_tx = 8'h00;    // 각자 보낼 값
    wire [7:0] m_rx; 
    wire [7:0] s_rx;                    // 각자 받은 값
    wire m_done; 
    wire s_done;
    wire sclk; 
    wire cs_n; 
    wire mosi;
    wire miso;        // SPI 선 4개

    spi_master #(.HALF_DIV(5)) u_master (
        .clk(clk), .rst_n(rst_n), .start(start),
        .tx_data(m_tx), .rx_data(m_rx), .done(m_done),
        .sclk(sclk), .cs_n(cs_n), .mosi(mosi), .miso(miso)
    );

    spi_slave u_slave (
        .clk(clk), .rst_n(rst_n),
        .tx_data(s_tx), .rx_data(s_rx), .done(s_done),
        .sclk(sclk), .cs_n(cs_n), .mosi(mosi), .miso(miso)
    );

    always #5 clk = ~clk;

    always @(posedge sclk)
        $display("%0d ns: MOSI = %b, MISO = %b", $time, mosi, miso);

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        @(negedge clk);
        m_tx  = 8'hA5;
        s_tx  = 8'h3C;
        start = 1;
        @(negedge clk);
        start = 0;

        @(posedge m_done);
        $display("%0d ns: master rx = %h, slave rx = %h", $time, m_rx, s_rx);

        repeat (5) @(negedge clk);
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![마스터-슬레이브 연결 파형](docs/spi_waveform.png)

| | 보낸 값 | 받은 값 |
|---|---------|---------|
| 마스터 | `A5` | `3C` |
| 슬레이브 | `3C` | `A5` |

두 값이 서로 바뀌었으므로 연결이 정상이다.

`miso`가 바뀌는 시점은 다음과 같다.

| 시간(ns) | 일어난 일 |
|----------|-----------|
| 235 | `sclk` 하강 |
| 265 | `miso` 변경 |
| 285 | 마스터가 읽음 |
