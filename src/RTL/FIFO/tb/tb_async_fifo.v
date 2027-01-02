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