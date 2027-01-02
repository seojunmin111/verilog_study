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