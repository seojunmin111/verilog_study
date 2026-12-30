# 계산기 (Calculator)

Verilog의 기초를 학습하기 위해 만든 사칙연산 계산기이다.

## 1. 코드 설계

[`rtl/calculator.v`](rtl/calculator.v)

```verilog
module calculator(
	input wire[5:0] x,
	input wire[5:0] y,

	output wire[6:0] add,
	output wire[6:0] sub,
	output wire[11:0] mul,
	output wire[5:0] div
);
	assign add = x + y;
	assign sub = x - y;
	assign mul = x * y;
	assign div = x / y;
endmodule
```

계산기에는 입력 X, Y와 더하기, 빼기, 곱하기, 나누기 같은 기본적인 사칙연산이 있고, 출력으로 연산 결과가 나온다. 이게 계산기 동작의 전부이다.

계산기에서 연산을 수행하는 부분을 모듈(module)이라 한다. 이는 하드웨어에서 동작을 수행하는 핵심적인 부분이다. X와 Y는 input(입력)이고, 반대로 연산 결과가 나오는 부분은 output(출력)이다.

## 2. 코드 분석

- 입력이 되는 부분은 `input wire`, 출력은 `output wire`가 된다. `wire`는 "선"이라는 뜻으로, 입력으로 들어온 신호를 모듈 내부로 "연결"해 주고, 모듈에서 밖으로 나가는 신호를 "연결"한다.
- `[5:0]`은 사용할 숫자의 범위를 설정한 것이다. 0부터 5까지 총 6비트를 사용하고, 2^6 = 64개, 즉 0부터 63까지 표현할 수 있다. 만약 `[9:0]`이라면 총 10비트이며, 2^10으로 0부터 1023까지 표현한다.
- `assign`은 모듈 내부에서 output까지 연결한다. `assign add = x + y;`는 x + y를 add에 연결한다고 생각하면 된다.

## 3. 테스트벤치

[`tb/tb_calculator.v`](tb/tb_calculator.v)

```verilog
module tb_calculator();
	reg [5:0] x = 6'd4;
	reg [5:0] y = 6'd2;
		
	wire[6:0]  add;
	wire[6:0]  sub;
	wire[11:0]  mul;
	wire[5:0]  div;
		
calculator u_calculator(
	.x ( x ),
	.y ( y ),
		
	.add( add ),
	.sub ( sub ),
	.mul ( mul ),
	.div ( div )
);
initial begin
    x = 6'd4;  y = 6'd2;  #10;
    x = 6'd10; y = 6'd3;  #10;
    x = 6'd20; y = 6'd5;  #10;
    x = 6'd63; y = 6'd63; #10;
    x = 6'd3;  y = 6'd5;  #10;   
    x = 6'd7;  y = 6'd0;  #10;
    $finish;
end
endmodule
```

## 4. 시뮬레이션 결과 (Vivado)

![계산기 파형](docs/waveform.png)

마지막 구간에서 `div`가 빨간색 `XX`인 것은 오류가 아니다. 7 ÷ 0처럼 0으로 나눈 결과는 알 수 없으므로 시뮬레이터가 X로 표시한 것이다.
