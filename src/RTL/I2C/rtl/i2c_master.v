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
