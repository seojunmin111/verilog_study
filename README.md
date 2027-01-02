# verilog_study

Verilog로 디지털 논리 회로부터 통신 회로까지 직접 설계하고, 테스트벤치와 Vivado 시뮬레이션으로 검증한 학습 기록입니다.

폴더마다 개념, 설계 코드, 테스트벤치, 파형 분석을 README로 정리했습니다.

## 1. 기초 회로

| 회로 | 설명 |
|------|------|
| [계산기](src/fundamental/calculator/README.md) | 사칙연산으로 배우는 Verilog 기초 |
| [인코더](src/fundamental/encoder/README.md) | 4-to-2 우선순위 인코더 |
| [디코더](src/fundamental/decoder/README.md) | 2-to-4 디코더 |
| [MUX](src/fundamental/MUX/README.md) | 4-to-1 멀티플렉서 |
| [DEMUX](src/fundamental/DEMUX/README.md) | 1-to-4 디멀티플렉서 |
| [비교기](src/fundamental/comparator/README.md) | 4비트 비교기 |
| [가산기](src/fundamental/Adder/README.md) | 반가산기, 전가산기, 4비트 가산기 |
| [감산기](src/fundamental/subtractor/README.md) | 반감산기, 전감산기, 4비트 감산기 |
| [D 플립플롭](src/fundamental/FlipFlop/D_flipflop/README.md) | 동기 / 비동기 리셋 |
| [JK 플립플롭](src/fundamental/FlipFlop/JK_flipflop/README.md) | 동기 / 비동기 리셋 |
| [T 플립플롭](src/fundamental/FlipFlop/T_flipflop/README.md) | 동기 / 비동기 리셋 |
| [레지스터](src/fundamental/register/README.md) | 8비트, 동기 리셋, 인에이블 |
| [카운터](src/fundamental/Counter/README.md) | T 플립플롭 3개로 만든 3비트 카운터 |

## 2. ALU

| 회로 | 설명 |
|------|------|
| [기본 ALU](src/RTL/ALU/fundamental_ALU/README.md) | 덧셈, 뺄셈, AND, OR |
| [가감산기](src/RTL/ALU/add_sub4/README.md) | 2의 보수를 이용한 4비트 가감산기 |
| [ALU + 가감산기](src/RTL/ALU/alu_struct/README.md) | 직접 만든 가감산기를 넣은 ALU |
| [상태 플래그](src/RTL/ALU/flags/README.md) | Zero, Negative, Carry, Overflow |

## 3. 상태 머신과 시계

| 회로 | 설명 |
|------|------|
| [신호등](src/RTL/traffic_light/README.md) | 상태도를 코드로 옮긴 FSM |
| [디지털 시계](src/RTL/digital_clock_display/digital_clock/README.md) | 시, 분, 초 카운터 |
| [디지털 시계 + 7세그먼트](src/RTL/digital_clock_display/digital_all/README.md) | 1초 생성기와 표시 장치 |

## 4. 통신

| 회로 | 설명 |
|------|------|
| [UART](src/RTL/UART/README.md) | 보레이트 생성기, TX, RX, 0~255 루프백 |
| [SPI](src/RTL/SPI/README.md) | Mode 0 마스터와 슬레이브 |
| [I2C](src/RTL/I2C/README.md) | 마스터와 슬레이브, 쓰기/읽기 시퀀스 검증 |

## 5. FIFO

| 회로 | 설명 |
|------|------|
| [동기식 / 비동기식 FIFO](src/RTL/FIFO/README.md) | 오버플로와 언더플로 차단, 그레이 코드, 2단 동기화 |

## 폴더 구성

| 폴더 | 내용 |
|------|------|
| `rtl/` | 설계 코드 |
| `tb/` | 테스트벤치 |
| `docs/` | 파형과 회로도 |

## 사용 도구

- Verilog HDL
- Xilinx Vivado
