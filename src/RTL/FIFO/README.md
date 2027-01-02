# 동기식 FIFO & 비동기식 FIFO

FIFO(First In, First Out)는 먼저 들어온 데이터가 먼저 나가는 저장 공간이다. 8비트 데이터, 깊이 4로 동기식과 비동기식을 모두 설계하고 오버플로와 언더플로를 검증했다.

## 폴더 구조

```
FIFO/
├── README.md
├── rtl/
│   ├── sync_fifo.v            # 동기식 FIFO
│   ├── sync_2ff.v             # 2단 동기화
│   └── async_fifo.v           # 비동기식 FIFO (sync_2ff 사용)
├── tb/
│   ├── tb_sync_fifo_wave.v    # 동기식 파형 확인용
│   ├── tb_sync_fifo.v         # 동기식 자동 검증
│   ├── tb_async_fifo_wave.v   # 비동기식 파형 확인용
│   └── tb_async_fifo.v        # 비동기식 자동 검증
└── docs/                      # 파형, 회로도
```

## 목차

1. [동기식 FIFO 개념](#1-동기식-fifo-개념)
2. [동기식 FIFO 설계와 검증](#2-동기식-fifo-설계와-검증)
3. [비동기식 FIFO 개념](#3-비동기식-fifo-개념)
4. [비동기식 FIFO 설계와 검증](#4-비동기식-fifo-설계와-검증)

---

## 1. 동기식 FIFO 개념

### FIFO는 왜 필요할까?

UART로 데이터가 연달아 들어오는데, 받는 회로가 잠깐 다른 일을 하고 있다고 생각해 보자. 레지스터가 하나뿐이면 새 데이터가 이전 데이터를 덮어쓴다. 그래서 둘 사이에 잠시 줄을 세워 두는 저장 공간을 놓는다. 이것이 FIFO이다.

```
쓰는 쪽 → [ C ][ B ][ A ] → 읽는 쪽
           나중       먼저
```

동기식은 쓰는 쪽과 읽는 쪽이 같은 클럭을 쓴다.

FIFO는 잠깐 몰리는 데이터를 받아 준다. 쓰기가 읽기보다 계속 빠르면 깊이를 늘려도 언젠가는 가득 찬다.

### 신호

| 신호 | 역할 |
|------|------|
| `wr_en`, `din` | `wr_en`이 1이면 이번 클럭 엣지에 `din`을 넣는다 |
| `rd_en`, `dout` | `rd_en`이 1이면 이번 클럭 엣지에 하나를 꺼내 `dout`으로 내보낸다 |
| `full` | 꽉 차서 더 넣을 수 없다 |
| `empty` | 비어서 꺼낼 것이 없다 |

저장할 수 있는 칸의 수를 깊이(depth)라고 한다. 칸이 적어야 가득 차고 비는 모습을 파형으로 보기 쉬워서 깊이를 4로 정했다.

### 데이터를 옮기지 않고 줄 세우기

회로에서 매번 모든 데이터를 옮기는 것은 낭비이다. 데이터는 그대로 두고 위치를 가리키는 번호만 움직인다. 이 번호가 포인터이다.

- `wr_ptr`: 다음에 쓸 칸의 번호. 쓰고 나면 1 늘어난다.
- `rd_ptr`: 다음에 읽을 칸의 번호. 읽고 나면 1 늘어난다.

| 동작 | 칸 0 | 칸 1 | 칸 2 | 칸 3 | `wr_ptr` | `rd_ptr` |
|------|------|------|------|------|----------|----------|
| 리셋 | - | - | - | - | 0 | 0 |
| A 쓰기 | A | - | - | - | **1** | 0 |
| B 쓰기 | A | B | - | - | **2** | 0 |
| 읽기 (A 나옴) | (A) | B | - | - | 2 | **1** |

괄호 친 (A)는 지워진 것이 아니라 이미 읽어서 필요 없는 값이다. 포인터가 지나갔으니 나중에 덮어써도 된다.

칸이 4개이므로 칸 번호는 2비트이고, 3 다음에는 0으로 돌아간다. 그래서 칸들이 원형으로 이어진 것처럼 쓰인다.

### 몇 바퀴째인지 기억하기

칸 번호 2비트만 쓰면, 비었을 때도 4개가 가득 찼을 때도 두 포인터가 같아서 구별할 수 없다.

- empty: 읽기가 쓰기를 따라잡아서 같은 칸에 있다.
- full: 쓰기가 한 바퀴를 더 돌아서 같은 칸에 있다.

그래서 포인터 맨 앞에 바퀴 비트를 하나 붙인다.

**포인터 3비트 = [바퀴 비트 | 칸 번호 2비트]**

포인터는 여전히 1씩 늘리기만 하면 된다. `011`(3)에 1을 더하면 `100`이 되어 칸은 0으로 돌아가고 바퀴 비트는 저절로 뒤집힌다.

| 상황 | `wr_ptr` | `rd_ptr` | 칸 번호 | 바퀴 비트 |
|------|----------|----------|---------|-----------|
| 리셋 직후 (empty) | `0 00` | `0 00` | 같음 | 같음 |
| 4개 쓴 뒤 (full) | `1 00` | `0 00` | 같음 | **다름** |

들어 있는 개수는 두 포인터의 차이다. `wr_ptr = 101`, `rd_ptr = 011`이면 5 - 3 = 2개이다.

### 오버플로와 언더플로 막기

- 오버플로: `full`인데 쓰려는 것. 막지 않으면 가장 오래된 데이터를 덮어쓰고 `full` 신호까지 틀어진다.
- 언더플로: `empty`인데 읽으려는 것

이런 요청은 무시해야 한다. 포인터도 메모리도 바꾸지 않는다는 뜻이다. 그래서 요청과 실제 동작을 구분한다.

| | 요청 | 실제로 하는 조건 |
|---|------|------------------|
| 쓰기 | `wr_en` | `wr_en`이 1이고 `full`이 **아닐 때** |
| 읽기 | `rd_en` | `rd_en`이 1이고 `empty`가 **아닐 때** |

쓰기와 읽기는 포인터가 따로라서 같은 클럭에 함께 할 수 있다. 이때 규칙은 하나이다. **클럭 엣지 직전의 `full`과 `empty`만 보고, 쓰기와 읽기를 각각 따로 판단한다.**

| 엣지 직전 상태 | `full` | `empty` | 쓰기 | 읽기 | 엣지 후 개수 |
|----------------|--------|---------|------|------|--------------|
| 2개 들어 있음 | 0 | 0 | 됨 (+1) | 됨 (-1) | 2개 |
| empty (0개) | 0 | 1 | 됨 (+1) | 안 됨 | 1개 |
| full (4개) | 1 | 0 | 안 됨 | 됨 (-1) | 3개 |

`full`일 때 읽기가 함께 일어나면 곧 한 칸이 비는데도 쓰기가 안 되는 이유는, 읽기를 먼저 하는 것이 아니라 동시에 처리하기 때문이다. 둘 다 엣지 직전의 상태만 본다. 읽기로 생긴 빈칸은 엣지가 지난 뒤에야 보여서 쓰기는 다음 클럭부터 된다.

---

## 2. 동기식 FIFO 설계와 검증

### 설계 코드

[`rtl/sync_fifo.v`](rtl/sync_fifo.v)

```verilog
module sync_fifo(
    input wire clk,
    input wire rst_n,
    input wire wr_en,
    input wire [7:0] din,
    input wire rd_en,
    output reg [7:0] dout,
    output wire full,
    output wire empty
);
    reg [7:0] mem [0:3]; // 8비트짜리 칸 4개
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;       //  [2] 바퀴 비트, [1:0] 칸 번호

    assign empty = (wr_ptr == rd_ptr);
    assign full = (wr_ptr[1:0] == rd_ptr[1:0] && (wr_ptr[2] != rd_ptr[2]));

    wire do_write = wr_en && !full;
    wire do_read = rd_en && !empty;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
        end 
        else begin
            if (do_write) wr_ptr <= wr_ptr + 3'd1;
            if (do_read) rd_ptr <= rd_ptr + 3'd1;
        end
    end
    always @(posedge clk) begin
        if (do_write) mem[wr_ptr[1:0]] <= din;
    end
    
    always @(posedge clk or negedge rst_n) begin   
        if (!rst_n) dout <= 8'd0;
        else if (do_read) dout <= mem[rd_ptr[1:0]];
    end
endmodule
```

- 포인터의 두 `if`는 `else if`로 묶지 않는다. 묶으면 동시 요청에서 읽기가 빠진다.
- `mem`은 리셋하지 않아도 된다. 리셋하면 `empty`가 1이라 남은 값을 읽을 수 없다.

### 파형 확인용 테스트벤치

[`tb/tb_sync_fifo_wave.v`](tb/tb_sync_fifo_wave.v)

```verilog
`timescale 1ns/1ps
module tb_sync_fifo_wave;
    reg clk;
    reg rst_n;
    reg wr_en;
    reg rd_en;
    reg [7:0] din;
    wire [7:0] dout;
    wire full;
    wire empty;

    sync_fifo dut (.clk(clk), .rst_n(rst_n), .wr_en(wr_en), .din(din), .rd_en(rd_en), .dout(dout),
                    .full(full), .empty(empty));
    
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 rst_n = 1;

        @(negedge clk) wr_en = 1; din = 8'hA1;
        @(negedge clk) din = 8'hB2;
        @(negedge clk) din = 8'hC3;
        @(negedge clk) din = 8'hD4;
        @(negedge clk) din = 8'hE5;
        @(negedge clk) wr_en = 0;

        @(negedge clk) rd_en= 1;
        repeat (5) @(negedge clk);
        rd_en = 0;

        #30 $finish;
    end
endmodule
```

![동기식 FIFO 파형](docs/sync_fifo_wave_waveform.png)

170 ns까지의 파형이며 `empty`와 `full`이 정확하게 잘 나오고 있다. E5는 끝까지 나오지 않았고 A1도 덮어쓰지 않았다. 오버플로와 언더플로를 제대로 막은 모습을 볼 수 있다.

### 자동 검증 테스트벤치

받아들여진 데이터를 정답 모델에 기록하고, 매 클럭 FIFO의 출력과 비교해 오류를 자동으로 알려 주는 테스트벤치이다. 정해진 요청을 확인한 뒤 무작위 요청을 2000번 넣는다.

[`tb/tb_sync_fifo.v`](tb/tb_sync_fifo.v)

```verilog
`timescale 1ns/1ps
module tb_sync_fifo;
    reg clk;
    reg rst_n;
    reg wr_en;
    reg rd_en;
    reg [7:0] din;
    wire [7:0] dout;
    wire full;
    wire empty;

    // 정답 모델
    reg [7:0] model [0:4095];   // 받아들여진 데이터를 순서대로 기록
    reg [7:0] exp_dout;         // 나와야 하는 dout
    reg ok_w;                   // 쓰기가 받아들여져야 하는가
    reg ok_r;                   // 읽기가 받아들여져야 하는가
    integer wr_num;             // 쓴 횟수
    integer rd_num;             // 읽은 횟수
    integer count;              // 들어 있는 개수
    integer errors;
    integer i;

    sync_fifo dut (.clk(clk), .rst_n(rst_n), .wr_en(wr_en), .din(din), .rd_en(rd_en), .dout(dout),
                    .full(full), .empty(empty));

    initial clk = 0;
    always #5 clk = ~clk;

    // FIFO의 출력을 정답과 비교한다
    task check;
        begin
            if (full !== (count == 4) || empty !== (count == 0) || dout !== exp_dout) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL %0t: count=%0d full=%b empty=%b dout=%h (expected %h)",
                             $time, count, full, empty, dout, exp_dout);
            end
        end
    endtask

    // 한 클럭 동안 요청을 넣고, 엣지가 지난 뒤 비교한다
    task cycle(input w, input r, input [7:0] d);
        begin
            wr_en = w;
            rd_en = r;
            din = d;
            ok_w = w && (count < 4);
            ok_r = r && (count > 0);

            @(negedge clk);
            if (ok_w) begin
                model[wr_num] = d;
                wr_num = wr_num + 1;
            end
            if (ok_r) begin
                exp_dout = model[rd_num];
                rd_num = rd_num + 1;
            end
            count = wr_num - rd_num;
            check;
        end
    endtask

    initial begin
        errors = 0;
        wr_num = 0;
        rd_num = 0;
        count = 0;
        exp_dout = 8'h00;

        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 rst_n = 1;

        // 1) 리셋 직후
        @(negedge clk) check;

        // 2) 6번 쓰기: 뒤의 2번은 오버플로
        cycle(1, 0, 8'hA1);
        cycle(1, 0, 8'hB2);
        cycle(1, 0, 8'hC3);
        cycle(1, 0, 8'hD4);
        cycle(1, 0, 8'hE5);
        cycle(1, 0, 8'hF6);

        // 3) 6번 읽기: 뒤의 2번은 언더플로
        repeat (6) cycle(0, 1, 8'h00);

        // 4) 동시 요청: empty, 2개, full
        cycle(1, 1, 8'h11);
        cycle(1, 0, 8'h22);
        cycle(1, 1, 8'h33);
        cycle(1, 0, 8'h44);
        cycle(1, 0, 8'h55);
        cycle(1, 1, 8'h66);

        // 5) 무작위 요청 2000번
        for (i = 0; i < 2000; i = i + 1)
            cycle($random, $random, $random);

        if (errors == 0) $display("ALL PASS");
        else $display("%0d errors", errors);

        #30 $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![동기식 FIFO 자동 검증 전체 파형](docs/sync_fifo_waveform.png)

파형이 굉장히 복잡하다. `errors`는 끝까지 0이다. 중요한 부분을 확대해서 봐야 한다.

![동기식 FIFO 자동 검증 확대 파형](docs/sync_fifo_waveform_zoom.png)

0 ~ 250 ns를 확대했다.

| 시간 | 요청 | 결과 |
|------|------|------|
| 35~65 ns | a1, b2, c3, d4 쓰기 | 4개가 차서 `full` = 1 |
| 75, 85 ns | e5, f6 쓰기 | **오버플로 차단**: `wr_en`은 1인데 `ok_w`는 0, `wr_num`은 4 그대로 |
| 95~125 ns | 읽기 4번 | a1, b2, c3, d4가 나오고 `empty` = 1 |
| 135, 145 ns | 읽기 2번 더 | **언더플로 차단**: `dout`은 d4 그대로 |
| 155 ns | empty에서 동시 요청 (11) | 쓰기만 됨, `dout`은 그대로 |
| 175 ns | 2개일 때 동시 요청 (33) | 둘 다 됨, `dout` = 11 |
| 205 ns | full에서 동시 요청 (66) | 읽기만 됨, `dout` = 22, `full` = 0 |

### 회로도

![동기식 FIFO 회로도](docs/sync_fifo_schematic.png)

---

## 3. 비동기식 FIFO 개념

비동기식 FIFO는 클럭이 다른 두 쪽이 어떻게 안전하게 정보를 주고받는지 알아야 한다.

### 두 개의 클럭

| | 쓰는 쪽 | 읽는 쪽 |
|---|---------|---------|
| 클럭 | `wr_clk` | `rd_clk` |
| 움직이는 포인터 | `wr_ptr` | `rd_ptr` |
| 필요한 신호 | `full` | `empty` |

`full`과 `empty`를 판정하려면 두 포인터를 비교해야 한다. 그런데 이제 두 포인터가 서로 다른 클럭으로 움직인다.

### setup / hold와 메타스태빌리티

플립플롭은 클럭 엣지에서 입력을 사진 찍듯 저장한다. 찍는 순간 피사체가 움직이면 사진이 흔들리듯, 엣지 바로 앞뒤의 짧은 시간 동안 입력이 멈춰 있어야 한다. 엣지 앞의 시간을 setup, 뒤의 시간을 hold라고 한다.

- 클럭이 하나일 때: 신호는 엣지 직후에 바뀌고 다음 엣지 전에 안정된다. 회로 도구가 이 규칙을 확인한다.
- 클럭이 둘일 때: 상대의 신호가 언제 바뀔지 알 수 없어서, 언젠가는 반드시 규칙이 깨진다.

규칙이 깨지면 출력이 0도 1도 아닌 어중간한 상태에 잠시 머물 수 있다. 이것이 **메타스태빌리티**이다. 결국 0이나 1로 정해지지만 언제, 어느 쪽일지는 알 수 없다.

주의할 점은 일반적인 Verilog 시뮬레이션에서는 이 현상이 보이지 않는다는 것이다. 파형은 멀쩡한데 실제 보드에서만 가끔 틀리는 버그이기 때문에 설계할 때 미리 막아야 한다.

### 2단 동기화: 플립플롭 두 개로 받기

메타스태빌리티는 완전히 없앨 수 없다. 대신 안정될 시간을 주고 나서 쓴다. 받는 쪽 클럭으로 움직이는 플립플롭을 두 개 이어 붙이면 된다.

```
보내는 쪽 신호 → [ FF1 ] → meta → [ FF2 ] → q → 사용
                   ↑                ↑
              받는 쪽 클럭      받는 쪽 클럭
```

- 첫 번째(`meta`)는 흔들릴 수 있으니 아무 데도 쓰지 않는다.
- 두 번째(`q`)는 한 클럭 동안 안정된 뒤의 값이라 사용한다.
- 문제가 될 확률을 아주 작게 줄이는 방법이다.

그 대가는 1~2클럭쯤의 지연이다. 받는 쪽은 항상 상대 포인터의 조금 지난 값을 보게 된다.

### 그레이 코드: 여러 비트를 한꺼번에 넘기기

2단 동기화는 1비트에는 충분하다. 그런데 포인터는 3비트이고, 비트마다 도착하는 시간이 조금씩 다르다.

`wr_ptr`이 3에서 4로 바뀌는 순간은 `011` → `100`으로 3비트가 모두 바뀐다. 바뀌는 도중에 읽으면 어떤 비트는 예전 값, 어떤 비트는 새 값으로 잡혀 `111`(7)처럼 실제로는 없었던 값이 나올 수 있다.

그래서 한 번에 한 비트만 바뀌는 그레이 코드를 쓴다. 도중에 읽어도 예전 값이나 새 값 중 하나이다. 만드는 방법은 한 줄이다.

```verilog
gray = bin ^ (bin >> 1);
```

`^`는 XOR로, 두 비트가 다르면 1, 같으면 0이다. `>> 1`은 오른쪽으로 한 칸 미는 것이다. 3을 바꿔 보면 이렇다.

```
bin      = 0 1 1
bin >> 1 = 0 0 1
gray     = 0 1 0
```

| 숫자 | bin | gray |
|------|-----|------|
| 0 | `000` | `000` |
| 1 | `001` | `001` |
| 2 | `010` | `011` |
| 3 | `011` | `010` |
| 4 | `100` | `110` |
| 5 | `101` | `111` |
| 6 | `110` | `101` |
| 7 | `111` | `100` |

### 그레이 코드로 판정하기

각자 자기 포인터와 동기화되어 넘어온 상대 포인터를 비교한다.

| 판정 | 하는 쪽 | 비교하는 두 값 |
|------|---------|----------------|
| `empty` | 읽는 쪽 (`rd_clk`) | 내 `rd_gray` ↔ 넘어온 `wr_gray` |
| `full` | 쓰는 쪽 (`wr_clk`) | 내 `wr_gray` ↔ 넘어온 `rd_gray` |

`empty`는 쉽다. 숫자가 같으면 그레이 코드도 같으니, 두 값이 완전히 같으면 `empty`이다.

`full`은 쓰기가 4번 앞선 상태이다. 2진수에서는 "맨 앞 비트만 다르고 나머지는 같다"였는데, 그레이 코드에서는 이렇다. 네 줄 모두 `full`인 상태이다.

| 읽은 횟수 | 쓴 횟수 | `rd_gray` | `wr_gray` |
|-----------|---------|-----------|-----------|
| 0 | 4 | `000` | `110` |
| 1 | 5 | `001` | `111` |
| 2 | 6 | `011` | `101` |
| 3 | 7 | `010` | `100` |

정리하면 다음과 같다.

- `empty`: `rd_gray`와 `wr_gray`가 완전히 같을 때
- `full`: 상위 2비트가 서로 반대이고 나머지 비트는 같을 때

---

## 4. 비동기식 FIFO 설계와 검증

### 2단 동기화 모듈

[`rtl/sync_2ff.v`](rtl/sync_2ff.v)

```verilog
module sync_2ff(
    input wire clk,           // 받는 쪽 클럭
    input wire rst_n,         // 받는 쪽 리셋
    input wire [2:0] d,
    output reg [2:0] q
);
    reg [2:0] meta;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            meta <= 3'd0;
            q <= 3'd0;
        end
        else begin
            meta <= d;
            q <= meta;
        end
    end
endmodule
```

### 비동기식 FIFO 본체

[`rtl/async_fifo.v`](rtl/async_fifo.v)

```verilog
module async_fifo(
    input wire wr_clk,
    input wire wr_rst_n,
    input wire wr_en,
    input wire [7:0] din,
    output wire full,

    input wire rd_clk,
    input wire rd_rst_n,
    input wire rd_en,
    output reg [7:0] dout,
    output wire empty
);
    reg [7:0] mem [0:3];      // 8비트짜리 칸 4개

    reg [2:0] wr_bin;
    reg [2:0] wr_gray;
    reg [2:0] rd_bin;
    reg [2:0] rd_gray;
    wire [2:0] wr_gray_sync;  // 읽는 쪽으로 넘어온 쓰기 포인터
    wire [2:0] rd_gray_sync;  // 쓰는 쪽으로 넘어온 읽기 포인터

    // 5단계-1: 동기화
    sync_2ff u_wr2rd (.clk(rd_clk), .rst_n(rd_rst_n), .d(wr_gray), .q(wr_gray_sync));
    sync_2ff u_rd2wr (.clk(wr_clk), .rst_n(wr_rst_n), .d(rd_gray), .q(rd_gray_sync));

    // 5단계-2: 쓰는 쪽 (wr_clk)
    wire do_write = wr_en && !full;
    wire [2:0] wr_bin_next = wr_bin + do_write;
    wire [2:0] wr_gray_next = wr_bin_next ^ (wr_bin_next >> 1);

    always @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wr_bin <= 3'd0;
            wr_gray <= 3'd0;
        end
        else begin
            wr_bin <= wr_bin_next;
            wr_gray <= wr_gray_next;
        end
    end

    assign full = (wr_gray[2:1] == ~rd_gray_sync[2:1]) && (wr_gray[0] == rd_gray_sync[0]);

    // 5단계-3: 읽는 쪽 (rd_clk)
    wire do_read = rd_en && !empty;
    wire [2:0] rd_bin_next = rd_bin + do_read;
    wire [2:0] rd_gray_next = rd_bin_next ^ (rd_bin_next >> 1);

    always @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rd_bin <= 3'd0;
            rd_gray <= 3'd0;
        end
        else begin
            rd_bin <= rd_bin_next;
            rd_gray <= rd_gray_next;
        end
    end

    assign empty = (rd_gray == wr_gray_sync);

    // 5단계-4: 메모리
    always @(posedge wr_clk) begin
        if (do_write) mem[wr_bin[1:0]] <= din;
    end

    always @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) dout <= 8'd0;
        else if (do_read) dout <= mem[rd_bin[1:0]];
    end
endmodule
```

- `bin`은 메모리 칸을 고를 때, `gray`는 상대에게 넘기고 비교할 때 쓴다.
- `gray`는 플립플롭에 저장한 뒤 넘긴다. XOR 출력은 계산 도중 잠깐 흔들릴 수 있다.
- 데이터는 동기화하지 않아도 된다. 읽는 쪽이 새 포인터를 볼 때는 이미 `mem`에 저장되어 있고, `full`이 덮어쓰기를 막는다.

### 파형 확인용 테스트벤치

[`tb/tb_async_fifo_wave.v`](tb/tb_async_fifo_wave.v)

```verilog
`timescale 1ns/1ps
module tb_async_fifo_wave;
    reg wr_clk;
    reg wr_rst_n;
    reg wr_en;
    reg [7:0] din;
    wire full;

    reg rd_clk;
    reg rd_rst_n;
    reg rd_en;
    wire [7:0] dout;
    wire empty;

    async_fifo dut (.wr_clk(wr_clk), .wr_rst_n(wr_rst_n), .wr_en(wr_en), .din(din), .full(full),
                    .rd_clk(rd_clk), .rd_rst_n(rd_rst_n), .rd_en(rd_en), .dout(dout), .empty(empty));

    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;    // 주기 10 ns

    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;    // 주기 14 ns

    initial begin
        wr_rst_n = 0;
        rd_rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 wr_rst_n = 1;
        rd_rst_n = 1;

        // 쓰기 요청 5번
        @(negedge wr_clk) wr_en = 1; din = 8'hA1;
        @(negedge wr_clk) din = 8'hB2;
        @(negedge wr_clk) din = 8'hC3;
        @(negedge wr_clk) din = 8'hD4;
        @(negedge wr_clk) din = 8'hE5;
        @(negedge wr_clk) wr_en = 0;

        // 읽기 요청 5번
        #30;
        @(negedge rd_clk) rd_en = 1;
        repeat (5) @(negedge rd_clk);
        rd_en = 0;

        #50 $finish;
    end
endmodule
```

![비동기식 FIFO 파형](docs/async_fifo_wave_waveform.png)

| 시간 | 파형 | 의미 |
|------|------|------|
| 35 ns | a1 저장 | `empty`는 아직 1 |
| 63 ns | `empty` 1 → 0 | `wr_gray`가 플립플롭 두 개(49, 63 ns)를 거쳐 도착 |
| 65 ns | `full` 0 → 1 | 4번째 쓰기와 **동시에** 켜짐 |
| 75 ns | e5 쓰기 요청 | **오버플로 차단** |
| 119 ns | `dout` = a1 | 첫 번째 읽기, `full`은 아직 1 |
| 135 ns | `full` 1 → 0 | `rd_gray`가 125, 135 ns를 거쳐 도착 |
| 161 ns | `dout` = d4, `empty` = 1 | 마지막 읽기와 **동시에** 켜짐 |
| 175 ns | 5번째 읽기 요청 | **언더플로 차단**, d4 유지 |

### 자동 검증 테스트벤치

두 클럭의 속도를 바꿔 가며 무작위로 쓰고 읽어서, 오버플로와 언더플로가 없는지와 데이터 순서가 맞는지 확인한다.

[`tb/tb_async_fifo.v`](tb/tb_async_fifo.v)

```verilog
`timescale 1ns/1ps
module tb_async_fifo;
    reg wr_clk;
    reg wr_rst_n;
    reg wr_en;
    reg [7:0] din;
    wire full;

    reg rd_clk;
    reg rd_rst_n;
    reg rd_en;
    wire [7:0] dout;
    wire empty;

    // 클럭과 요청 조절
    integer wr_half;            // wr_clk 반주기
    integer rd_half;            // rd_clk 반주기
    reg wr_on;                  // 1이면 쓰기 요청을 무작위로 넣음
    reg rd_on;                  // 1이면 읽기 요청을 무작위로 넣음

    // 정답 모델
    reg [7:0] model [0:16383];  // 받아들여진 데이터를 순서대로 기록
    reg [7:0] exp_dout;         // 나와야 하는 dout
    integer wr_num;             // 쓴 횟수
    integer rd_num;             // 읽은 횟수
    integer wr_block;           // 막힌 쓰기 요청 횟수
    integer rd_block;           // 막힌 읽기 요청 횟수
    integer errors;

    async_fifo dut (.wr_clk(wr_clk), .wr_rst_n(wr_rst_n), .wr_en(wr_en), .din(din), .full(full),
                    .rd_clk(rd_clk), .rd_rst_n(rd_rst_n), .rd_en(rd_en), .dout(dout), .empty(empty));

    initial begin
        wr_clk = 0;
        wr_half = 5;
        forever #(wr_half) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        rd_half = 7;
        forever #(rd_half) rd_clk = ~rd_clk;
    end

    // 요청 넣기
    always @(negedge wr_clk) begin
        wr_en = wr_on && ($random % 4 != 0);
        din = $random;
    end

    always @(negedge rd_clk) begin
        rd_en = rd_on && ($random % 4 != 0);
    end

    // 쓰기 검사: 이미 4개인데 받아들이면 오버플로
    always @(posedge wr_clk) begin
        if (wr_rst_n && wr_en && !full) begin
            if (wr_num - rd_num >= 4) begin
                errors = errors + 1;
                if (errors <= 10) $display("FAIL %0t: overflow", $time);
            end
            model[wr_num] = din;
            wr_num = wr_num + 1;
        end
        if (wr_rst_n && wr_en && full) wr_block = wr_block + 1;
    end

    // 읽기 검사: 0개인데 받아들이면 언더플로
    always @(posedge rd_clk) begin
        if (rd_rst_n && rd_en && !empty) begin
            if (wr_num - rd_num <= 0) begin
                errors = errors + 1;
                if (errors <= 10) $display("FAIL %0t: underflow", $time);
            end
            exp_dout = model[rd_num];
            rd_num = rd_num + 1;
        end
        if (rd_rst_n && rd_en && empty) rd_block = rd_block + 1;
        #1;
        if (dout !== exp_dout) begin
            errors = errors + 1;
            if (errors <= 10) $display("FAIL %0t: dout=%h (expected %h)", $time, dout, exp_dout);
        end
    end

    initial begin
        wr_on = 0;
        rd_on = 0;
        wr_num = 0;
        rd_num = 0;
        wr_block = 0;
        rd_block = 0;
        errors = 0;
        exp_dout = 8'h00;

        wr_rst_n = 0;
        rd_rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 wr_rst_n = 1;
        rd_rst_n = 1;

        // 1) 쓰기만: 4개가 찬 뒤는 오버플로 요청
        wr_on = 1;
        #200 wr_on = 0;

        // 2) 읽기만: 4개를 꺼낸 뒤는 언더플로 요청
        #50 rd_on = 1;
        #200;

        // 3) 비슷한 속도로 동시에
        wr_on = 1;
        #20000;

        // 4) 쓰기가 훨씬 빠름
        rd_half = 23;
        #20000;

        // 5) 읽기가 훨씬 빠름
        wr_half = 23;
        rd_half = 5;
        #20000;

        // 6) 쓰기를 멈추고 남은 데이터를 모두 꺼냄
        wr_on = 0;
        #1000;
        if (wr_num != rd_num || wr_num < 1000) begin
            errors = errors + 1;
            $display("FAIL: wr_num=%0d rd_num=%0d", wr_num, rd_num);
        end

        $display("write=%0d read=%0d blocked write=%0d blocked read=%0d", wr_num, rd_num, wr_block, rd_block);
        if (errors == 0) $display("ALL PASS");
        else $display("%0d errors", errors);
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![비동기식 FIFO 자동 검증 전체 파형](docs/async_fifo_waveform.png)

굉장히 복잡한 모습이다. `errors`는 끝까지 0이다. 중요한 부분을 확대해서 보면 다음과 같다.

![비동기식 FIFO 자동 검증 확대 파형](docs/async_fifo_waveform_zoom.png)

0 ~ 500 ns를 확대한 모습이다.

| 시간 | 구간 | 결과 |
|------|------|------|
| 22~222 ns | 쓰기만 | `full`이 된 뒤로는 `wr_en`이 1이어도 `wr_num`은 4에서 멈추고 `wr_block`만 늘어난다 (**오버플로 차단**) |
| 272~472 ns | 읽기만 | `empty`가 1이 되고, `rd_num`은 4에서 멈추고 `rd_block`만 늘어난다 (**언더플로 차단**) |
| 472 ns 직후 | 쓰기 다시 시작 | 첫 쓰기 뒤에도 `empty`가 바로 0이 되지 않는 동기화 지연이 보인다 |

### 회로도

![비동기식 FIFO 회로도](docs/async_fifo_schematic.png)
