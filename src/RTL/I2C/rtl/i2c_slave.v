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