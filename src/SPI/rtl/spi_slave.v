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