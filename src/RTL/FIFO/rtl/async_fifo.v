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