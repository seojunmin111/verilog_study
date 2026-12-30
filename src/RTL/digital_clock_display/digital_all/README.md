# 디지털 시계 + 7세그먼트 표시

[digital_clock](../digital_clock/README.md)을 발전시켜, 실제 1초마다 세고 그 시각을 7세그먼트 모양으로 바꾸는 시계이다.

## 1. 전체 구조

```
clock_top
 ├ digital_clock_tick   시각 세기 (시, 분, 초)
 │  └ tick_1s           1초마다 신호 1번
 └ clock_display        두 자리로 나누기
    └ seg7 × 6          숫자를 불 모양으로
```

1. 1초마다 한 번 신호를 보낸다.
2. 시, 분, 초를 센다.
3. 두 자리로 나눠 seg7에 전달한다.
4. 숫자를 불 모양으로 바꾼다.
5. 시계와 화면을 전선으로 이어준다.

---

## 2. tick_1s: 1초 만들기

보드 클럭은 1초에 1억 번 뛰므로, 1억 번 세고 한 번만 tick을 낸다.

| rst | tick | 다음 cnt |
|-----|------|----------|
| 1 | X | 0 |
| 0 | 1 | 0 |
| 0 | 0 | cnt + 1 |

[`rtl/tick_1s.v`](rtl/tick_1s.v)

```verilog
module tick_1s #(
    parameter MAX = 100_000_000      // 1초 동안의 클럭 수
)(
    input  clk,
    input  rst,
    output tick
);
    reg [26:0] cnt;

    assign tick = (cnt == MAX - 1);

    always @(posedge clk or posedge rst) begin
        if (rst)
            cnt <= 0;
        else if (tick)
            cnt <= 0;
        else
            cnt <= cnt + 1;
    end
endmodule
```

[`tb/tb_tick_1s.v`](tb/tb_tick_1s.v)

```verilog
module tb_tick_1s;
    reg  clk;
    reg  rst;
    wire tick;

    tick_1s #(.MAX(5)) dut (.clk(clk), .rst(rst), .tick(tick));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $monitor("time=%0t cnt=%0d tick=%b", $time, dut.cnt, tick);

        rst = 1; #12;
        rst = 0; #200;
        $finish;
    end
endmodule
```

---

## 3. digital_clock_tick: 시각 세기

| 카운터 | 움직이라는 신호 | 지금 값 | 다음 값 |
|--------|-----------------|---------|---------|
| 초 | `tick` = 0 | 아무 값 | 그대로 |
| 초 | `tick` = 1 | 0~58 | +1 |
| 초 | `tick` = 1 | 59 | 0 |
| 분 | `sec_done` = 0 | 아무 값 | 그대로 |
| 분 | `sec_done` = 1 | 0~58 | +1 |
| 분 | `sec_done` = 1 | 59 | 0 |
| 시 | `min_done` = 0 | 아무 값 | 그대로 |
| 시 | `min_done` = 1 | 0~22 | +1 |
| 시 | `min_done` = 1 | 23 | 0 |

| tick | sec == 59 | min == 59 | sec_done | min_done |
|------|-----------|-----------|----------|----------|
| 0 | X | X | 0 | 0 |
| 1 | 0 | X | 0 | 0 |
| 1 | 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 1 | 1 |

[`rtl/digital_clock_tick.v`](rtl/digital_clock_tick.v)

```verilog
module digital_clock_tick #(
    parameter MAX = 100_000_000
)(
    input            clk,
    input            rst,
    output reg [4:0] hour,
    output reg [5:0] min,
    output reg [5:0] sec
);
    wire tick;
    wire sec_done;
    wire min_done;

    // 1초마다 한 번 1이 되는 신호
    tick_1s #(.MAX(MAX)) u_tick (.clk(clk), .rst(rst), .tick(tick));

    assign sec_done = tick     && (sec == 59);
    assign min_done = sec_done && (min == 59);

    // 초: 1초가 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            sec <= 0;
        else if (tick) begin
            if (sec == 59)
                sec <= 0;
            else
                sec <= sec + 1;
        end
    end

    // 분: 1분이 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            min <= 0;
        else if (sec_done) begin
            if (min == 59)
                min <= 0;
            else
                min <= min + 1;
        end
    end

    // 시: 1시간이 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            hour <= 0;
        else if (min_done) begin
            if (hour == 23)
                hour <= 0;
            else
                hour <= hour + 1;
        end
    end
endmodule
```

테스트벤치에서는 1억 클럭을 기다릴 수 없으므로 5클럭 = 1초로 줄여서 하루를 확인한다.

[`tb/tb_digital_clock_tick.v`](tb/tb_digital_clock_tick.v)

```verilog
module tb_digital_clock_tick;
    reg        clk;
    reg        rst;
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;
    integer    n;         // 지난 클럭 수
    integer    t;         // 지난 시간(초)
    integer    errors;

    // 시험에서는 5클럭 = 1초
    digital_clock_tick #(.MAX(5)) dut (.clk(clk), .rst(rst),
                                       .hour(hour), .min(min), .sec(sec));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        errors = 0;
        rst = 1; #12;
        rst = 0;

        for (n = 1; n <= 86405 * 5; n = n + 1) begin
            @(negedge clk);
            t = n / 5;

            if (sec  !== t % 60 ||
                min  !== (t / 60) % 60 ||
                hour !== (t / 3600) % 24) begin
                errors = errors + 1;
                if (errors <= 5)
                    $display("ERROR: n=%0d t=%0d  %0d:%0d:%0d", n, t, hour, min, sec);
            end
        end

        if (errors == 0) $display("ALL PASS: 1 day");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

```
ALL PASS: 1 day
```

---

## 4. seg7: 숫자를 불 모양으로

```
     ─ a ─
    f     b
     ─ g ─
    e     c
     ─ d ─
```

| 숫자 | d3 d2 d1 d0 | a b c d e f g | 16진수 |
|------|-------------|---------------|--------|
| 0 | 0 0 0 0 | 1 1 1 1 1 1 0 | 7e |
| 1 | 0 0 0 1 | 0 1 1 0 0 0 0 | 30 |
| 2 | 0 0 1 0 | 1 1 0 1 1 0 1 | 6d |
| 3 | 0 0 1 1 | 1 1 1 1 0 0 1 | 79 |
| 4 | 0 1 0 0 | 0 1 1 0 0 1 1 | 33 |
| 5 | 0 1 0 1 | 1 0 1 1 0 1 1 | 5b |
| 6 | 0 1 1 0 | 1 0 1 1 1 1 1 | 5f |
| 7 | 0 1 1 1 | 1 1 1 0 0 0 0 | 70 |
| 8 | 1 0 0 0 | 1 1 1 1 1 1 1 | 7f |
| 9 | 1 0 0 1 | 1 1 1 1 0 1 1 | 7b |

[`rtl/seg7.v`](rtl/seg7.v)

```verilog
module seg7 (
    input      [3:0] digit,
    output reg [6:0] seg      // {a, b, c, d, e, f, g}
);
    always @(*) begin
        case (digit)
            4'd0:    seg = 7'b1111110;
            4'd1:    seg = 7'b0110000;
            4'd2:    seg = 7'b1101101;
            4'd3:    seg = 7'b1111001;
            4'd4:    seg = 7'b0110011;
            4'd5:    seg = 7'b1011011;
            4'd6:    seg = 7'b1011111;
            4'd7:    seg = 7'b1110000;
            4'd8:    seg = 7'b1111111;
            4'd9:    seg = 7'b1111011;
            default: seg = 7'b0000000;    // 10~15는 모두 끄기
        endcase
    end
endmodule
```

[`tb/tb_seg7.v`](tb/tb_seg7.v)

```verilog
module tb_seg7;
    reg  [3:0] digit;
    wire [6:0] seg;
    wire       a, b, c, d, e, f, g;
    integer    i;

    seg7 dut (.digit(digit), .seg(seg));

    assign {a, b, c, d, e, f, g} = seg;

    initial begin
        for (i = 0; i < 10; i = i + 1) begin
            digit = i;
            #10;
            $display("digit = %0d   seg = %b", digit, seg);
            $display(" %s ",   a ? "_" : " ");
            $display("%s%s%s", f ? "|" : " ", g ? "_" : " ", b ? "|" : " ");
            $display("%s%s%s", e ? "|" : " ", d ? "_" : " ", c ? "|" : " ");
        end
        $finish;
    end
endmodule
```

---

## 5. clock_display: 두 자리로 나누기

7세그먼트 하나에는 숫자가 한 자리만 들어가므로 나눈다.

| 값 | `/ 10` (앞자리) | `% 10` (뒷자리) |
|----|-----------------|-----------------|
| 7 | 0 | 7 |
| 27 | 2 | 7 |
| 34 | 3 | 4 |
| 59 | 5 | 9 |

[`rtl/clock_display.v`](rtl/clock_display.v)

```verilog
module clock_display (
    input  [4:0] hour,
    input  [5:0] min,
    input  [5:0] sec,
    output [6:0] seg_h1,
    output [6:0] seg_h0,
    output [6:0] seg_m1,
    output [6:0] seg_m0,
    output [6:0] seg_s1,
    output [6:0] seg_s0
);
    // 1. 앞자리와 뒷자리로 나누기
    wire [3:0] hour_tens = hour / 10;
    wire [3:0] hour_ones = hour % 10;
    wire [3:0] min_tens  = min / 10;
    wire [3:0] min_ones  = min % 10;
    wire [3:0] sec_tens  = sec / 10;
    wire [3:0] sec_ones  = sec % 10;

    // 2. seg7 상자에 넣기
    seg7 u_h1 (.digit(hour_tens), .seg(seg_h1));
    seg7 u_h0 (.digit(hour_ones), .seg(seg_h0));
    seg7 u_m1 (.digit(min_tens),  .seg(seg_m1));
    seg7 u_m0 (.digit(min_ones),  .seg(seg_m0));
    seg7 u_s1 (.digit(sec_tens),  .seg(seg_s1));
    seg7 u_s0 (.digit(sec_ones),  .seg(seg_s0));
endmodule
```

[`tb/tb_clock_display.v`](tb/tb_clock_display.v)

```verilog
module tb_clock_display;
    reg  [4:0] hour;
    reg  [5:0] min;
    reg  [5:0] sec;
    wire [6:0] h1, h0, m1, m0, s1, s0;

    clock_display dut (.hour(hour), .min(min), .sec(sec),
        .seg_h1(h1), .seg_h0(h0), .seg_m1(m1),
        .seg_m0(m0), .seg_s1(s1), .seg_s0(s0));

    initial begin
        // 12:34:56을 넣으면 1, 2, 3, 4, 5, 6 모양이 나와야 한다
        hour = 12; min = 34; sec = 56; #10;

        if (h1 === 7'b0110000 && h0 === 7'b1101101 &&
            m1 === 7'b1111001 && m0 === 7'b0110011 &&
            s1 === 7'b1011011 && s0 === 7'b1011111)
            $display("PASS: 12:34:56");
        else
            $display("FAIL");

        $finish;
    end
endmodule
```

```
PASS: 12:34:56
```

---

## 6. clock_top: 연결하기

[`rtl/clock_top.v`](rtl/clock_top.v)

```verilog
module clock_top #(
    parameter MAX = 100_000_000
)(
    input        clk,
    input        rst,
    output [6:0] seg_h1,
    output [6:0] seg_h0,
    output [6:0] seg_m1,
    output [6:0] seg_m0,
    output [6:0] seg_s1,
    output [6:0] seg_s0
);
    // 두 상자를 잇는 전선
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;

    // 시각을 계산하는 상자
    digital_clock_tick #(.MAX(MAX)) u_clock (
        .clk(clk),
        .rst(rst),
        .hour(hour),
        .min(min),
        .sec(sec)
    );

    // 불 모양으로 보여주는 상자
    clock_display u_display (
        .hour(hour),
        .min(min),
        .sec(sec),
        .seg_h1(seg_h1),
        .seg_h0(seg_h0),
        .seg_m1(seg_m1),
        .seg_m0(seg_m0),
        .seg_s1(seg_s1),
        .seg_s0(seg_s0)
    );
endmodule
```

[`tb/tb_clock_top.v`](tb/tb_clock_top.v)

```verilog
module tb_clock_top;
    reg        clk;
    reg        rst;
    wire [6:0] h1, h0, m1, m0, s1, s0;
    integer    t;

    clock_top #(.MAX(5)) dut (.clk(clk), .rst(rst),
        .seg_h1(h1), .seg_h0(h0), .seg_m1(m1),
        .seg_m0(m0), .seg_s1(s1), .seg_s0(s0));

    initial clk = 0;
    always #5 clk = ~clk;

    // 숫자 하나의 윗줄, 가운뎃줄, 아랫줄 그리기 (s = abcdefg)
    task top_line(input [6:0] s);
        $write(" %s  ", s[6] ? "_" : " ");
    endtask
    task mid_line(input [6:0] s);
        $write("%s%s%s ", s[1] ? "|" : " ", s[0] ? "_" : " ", s[5] ? "|" : " ");
    endtask
    task bot_line(input [6:0] s);
        $write("%s%s%s ", s[2] ? "|" : " ", s[3] ? "_" : " ", s[4] ? "|" : " ");
    endtask

    task draw;
        begin
            top_line(h1); top_line(h0); $write("  "); top_line(m1); top_line(m0); $write("  "); top_line(s1); top_line(s0); $write("\n");
            mid_line(h1); mid_line(h0); $write(". "); mid_line(m1); mid_line(m0); $write(". "); mid_line(s1); mid_line(s0); $write("\n");
            bot_line(h1); bot_line(h0); $write(". "); bot_line(m1); bot_line(m0); $write(". "); bot_line(s1); bot_line(s0); $write("\n\n");
        end
    endtask

    initial begin
        rst = 1; #12;
        rst = 0;
        for (t = 1; t <= 62; t = t + 1) begin
            repeat (5) @(negedge clk);     // 5클럭 = 1초
            if (t <= 3 || t >= 58) draw;
        end
        $finish;
    end
endmodule
```

### 시뮬레이션 결과 (Vivado)

![시계와 표시 장치 파형](docs/waveform.png)

`7e`는 0, `30`은 1, `6d`는 2 모양이다. 초의 앞자리(`s1`)가 0 → 1 → 2 → 3 → 4 → 5로 바뀐 뒤 다시 0이 되면서 분의 뒷자리(`m0`)가 1이 된다.
