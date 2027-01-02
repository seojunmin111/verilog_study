`timescale 1ns/1ps
module tb_sync_fifo;
    reg clk;
    reg rst_n;
    reg wr_en;
    reg rd_en;
    reg [7:0] din;
    wire [7:0] dout;
    wire full;
    wire empty;

    // 정답 모델
    reg [7:0] model [0:4095];   // 받아들여진 데이터를 순서대로 기록
    reg [7:0] exp_dout;         // 나와야 하는 dout
    reg ok_w;                   // 쓰기가 받아들여져야 하는가
    reg ok_r;                   // 읽기가 받아들여져야 하는가
    integer wr_num;             // 쓴 횟수
    integer rd_num;             // 읽은 횟수
    integer count;              // 들어 있는 개수
    integer errors;
    integer i;

    sync_fifo dut (.clk(clk), .rst_n(rst_n), .wr_en(wr_en), .din(din), .rd_en(rd_en), .dout(dout),
                    .full(full), .empty(empty));

    initial clk = 0;
    always #5 clk = ~clk;

    // FIFO의 출력을 정답과 비교한다
    task check;
        begin
            if (full !== (count == 4) || empty !== (count == 0) || dout !== exp_dout) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL %0t: count=%0d full=%b empty=%b dout=%h (expected %h)",
                             $time, count, full, empty, dout, exp_dout);
            end
        end
    endtask

    // 한 클럭 동안 요청을 넣고, 엣지가 지난 뒤 비교한다
    task cycle(input w, input r, input [7:0] d);
        begin
            wr_en = w;
            rd_en = r;
            din = d;
            ok_w = w && (count < 4);
            ok_r = r && (count > 0);

            @(negedge clk);
            if (ok_w) begin
                model[wr_num] = d;
                wr_num = wr_num + 1;
            end
            if (ok_r) begin
                exp_dout = model[rd_num];
                rd_num = rd_num + 1;
            end
            count = wr_num - rd_num;
            check;
        end
    endtask

    initial begin
        errors = 0;
        wr_num = 0;
        rd_num = 0;
        count = 0;
        exp_dout = 8'h00;

        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 8'h00;
        #22 rst_n = 1;

        // 1) 리셋 직후
        @(negedge clk) check;

        // 2) 6번 쓰기: 뒤의 2번은 오버플로
        cycle(1, 0, 8'hA1);
        cycle(1, 0, 8'hB2);
        cycle(1, 0, 8'hC3);
        cycle(1, 0, 8'hD4);
        cycle(1, 0, 8'hE5);
        cycle(1, 0, 8'hF6);

        // 3) 6번 읽기: 뒤의 2번은 언더플로
        repeat (6) cycle(0, 1, 8'h00);

        // 4) 동시 요청: empty, 2개, full
        cycle(1, 1, 8'h11);
        cycle(1, 0, 8'h22);
        cycle(1, 1, 8'h33);
        cycle(1, 0, 8'h44);
        cycle(1, 0, 8'h55);
        cycle(1, 1, 8'h66);

        // 5) 무작위 요청 2000번
        for (i = 0; i < 2000; i = i + 1)
            cycle($random, $random, $random);

        if (errors == 0) $display("ALL PASS");
        else $display("%0d errors", errors);

        #30 $finish;
    end
endmodule