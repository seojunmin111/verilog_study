# 디지털 시계 (Digital Clock)

클럭 1번을 1초로 보고 시, 분, 초를 세는 회로이다. 실제 1초를 만들고 화면에 표시하는 버전은 [digital_all](../digital_all/README.md)에 있다.

## 1. 개념

디지털 시계는 카운터 세 개를 이어 붙인 것이고, 앞 카운터가 끝날 때만 다음 카운터가 1 증가한다.

```
clk ─► [초 0~59] ─ sec_done ─► [분 0~59] ─ min_done ─► [시 0~23]
        59 → 0일 때              59 → 0일 때              23 → 0
        분에 1 전달              시에 1 전달
```

전가산기의 올림(cout)을 다음 자리로 넘기는 것과 같다. 상태도를 그리면 초만 60개지만, 모두 "1을 더한다"는 같은 규칙이라 `case` 대신 +1 한 줄로 쓸 수 있다.

- **초 카운터**: 0부터 59까지 담으려면 6비트(`[5:0]`)가 필요하다. 59까지 세면 0으로 돌아가고, 아직이면 `sec + 1`이 된다.
- **분 카운터**: 초가 끝났다는 신호 `sec_done`이 1일 때만 움직인다. `min_done`은 `sec_done`이 1이고 min이 59일 때 1이다.
- **시 카운터**: 분 카운터와 같은 형식이다. 다음으로 넘겨줄 자리가 없으니 `hour_done`은 만들지 않아도 된다.

## 2. 전이표

**초**

| rst | sec | 다음 sec |
|-----|-----|----------|
| 1 | X | 0 |
| 0 | 0~58 | sec + 1 |
| 0 | 59 | 0 |

**분**

| rst | sec_done | min | 다음 min |
|-----|----------|-----|----------|
| 1 | X | X | 0 |
| 0 | 0 | X | min (유지) |
| 0 | 1 | 0~58 | min + 1 |
| 0 | 1 | 59 | 0 |

**시**

| rst | min_done | hour | 다음 hour |
|-----|----------|------|-----------|
| 1 | X | X | 0 |
| 0 | 0 | X | hour (유지) |
| 0 | 1 | 0~22 | hour + 1 |
| 0 | 1 | 23 | 0 |

**바통 신호**

| sec == 59 | min == 59 | sec_done | min_done | 예 |
|-----------|-----------|----------|----------|----|
| 0 | 0 | 0 | 0 | 12:30:15 |
| 0 | 1 | 0 | 0 | 12:59:15 |
| 1 | 0 | 1 | 0 | 12:30:59 |
| 1 | 1 | 1 | **1** | 12:59:59 |

**끝을 알리는 식**: 59 = `111011`, 23 = `10111`이므로 1인 자리는 그대로, 0인 자리는 뒤집어 곱한다.

```
sec_done = s5·s4·s3·s2'·s1·s0
min_done = sec_done · (m5·m4·m3·m2'·m1·m0)
hour23   = h4·h3'·h2·h1·h0
```

## 3. 설계 코드

[`rtl/digital_clock.v`](rtl/digital_clock.v)

```verilog
module digital_clock(
    input clk,
    input rst,
    output reg [4:0] hour,
    output reg [5:0] min,
    output reg [5:0] sec
);
    wire sec_done;
    wire min_done;

    assign sec_done = (sec == 59);
    assign min_done = sec_done && (min == 59);
    
    //초카운터
    always @(posedge clk or posedge rst) begin
		if (rst)
				sec <= 0;
		else if (sec_done)
				sec <= 0;
		else 
				sec <= sec + 1;
    end

    // 분 카운터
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

    // 시 카운터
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

## 4. 테스트벤치

하루(86400초)보다 조금 더 돌리면서 매초 정답과 비교한다.

[`tb/tb_digital_clock.v`](tb/tb_digital_clock.v)

```verilog
module tb_digital_clock;
    reg clk;
    reg rst;
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;
    integer t;  // 리셋 후 지난 시간(초)
    integer errors;

    digital_clock dut (.clk(clk), .rst(rst), .hour(hour), .min(min), .sec(sec));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        errors = 0;
        rst = 1; #12;
        rst = 0;

        //하루(86400초) 보다 조금 더 돌리기
        for (t = 1; t <= 86405; t = t + 1) begin
            @(negedge clk);

            // 정답 비교
            if(sec !== t % 60 || min !== (t / 60) % 60 ||
                hour !== (t / 3600) % 24) begin
                errors = errors + 1;
                $display("ERROR: =%0d %0d:%0d:%0d", t, hour, min, sec);
            end

            //중요한 순간만 출력
            if( t == 59 || t == 60 || t == 3599 || t == 3600 ||
                t == 86399 || t == 86400)
               $display("t=%0d  %02d:%02d:%02d", t, hour, min, sec);
        end

        if (errors == 0) $display("ALL PASS: 1 day");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
```

## 5. 시뮬레이션 결과 (Vivado)

![디지털 시계 전체 파형](docs/waveform.png)

1시간이 지나는 부분을 확대해서 보면

![디지털 시계 확대 파형](docs/waveform_zoom.png)

초가 59에서 0으로 바뀌고, 분도 59에서 초가 끝나서 0이 되고, 시간은 1 증가한다.

```
ALL PASS: 1 day
```

## 6. 회로도

![디지털 시계 회로도](docs/schematic.png)

아름답다.
