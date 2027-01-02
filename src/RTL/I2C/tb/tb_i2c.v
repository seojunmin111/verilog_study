`timescale 1ns/1ps
// 쓰기/읽기 시퀀스 자동 검증
module tb_i2c;
    reg        clk, rst_n, start, rw;
    reg  [6:0] addr;
    reg  [7:0] wdata;
    wire [7:0] rdata, mem;
    wire       busy, ack_error;
    wire       scl, sda;
    integer    i, errors;

    pullup (scl);
    pullup (sda);

    i2c_master #(.DIV(4)) master (
        .clk(clk), .rst_n(rst_n), .start(start), .rw(rw),
        .addr(addr), .wdata(wdata), .rdata(rdata),
        .busy(busy), .ack_error(ack_error), .scl(scl), .sda(sda)
    );

    i2c_slave #(.MY_ADDR(7'h50)) slave (
        .clk(clk), .rst_n(rst_n), .mem(mem), .scl(scl), .sda(sda)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // 통신 한 번: 시작시키고 끝날 때까지 기다린다
    task transfer(input [6:0] a, input r, input [7:0] d);
        begin
            @(negedge clk);
            addr = a; rw = r; wdata = d; start = 1;
            @(negedge clk) start = 0;
            wait (!busy);
            repeat (10) @(negedge clk);
        end
    endtask

    // d를 쓰고, 다시 읽어서 비교한다
    task check_write_read(input [7:0] d);
        begin
            transfer(7'h50, 1'b0, d);
            if (ack_error !== 1'b0 || mem !== d) begin
                errors = errors + 1;
                $display("FAIL write: d=%h mem=%h ack_error=%b", d, mem, ack_error);
            end

            transfer(7'h50, 1'b1, 8'h00);
            if (ack_error !== 1'b0 || rdata !== d) begin
                errors = errors + 1;
                $display("FAIL read: d=%h rdata=%h ack_error=%b", d, rdata, ack_error);
            end
        end
    endtask

    initial begin
        errors = 0;
        rst_n = 0; start = 0; rw = 0; addr = 0; wdata = 0;
        #22 rst_n = 1;

        // 1) 0x3C를 쓰고 읽기 (파형으로 볼 부분)
        check_write_read(8'h3C);

        // 2) 없는 주소에 쓰기: NACK가 나오고 mem은 그대로여야 한다
        transfer(7'h51, 1'b0, 8'hFF);
        if (ack_error !== 1'b1 || mem !== 8'h3C) begin
            errors = errors + 1;
            $display("FAIL wrong address: mem=%h ack_error=%b", mem, ack_error);
        end

        // 3) 없는 주소에서 읽기: 역시 NACK가 나와야 한다
        transfer(7'h51, 1'b1, 8'h00);
        if (ack_error !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL wrong address read: ack_error=%b", ack_error);
        end

        // 4) 0x00부터 0xFF까지 모두 쓰고 읽기
        for (i = 0; i < 256; i = i + 1)
            check_write_read(i[7:0]);

        if (errors == 0) $display("ALL PASS");
        else             $display("%0d errors", errors);
        $finish;
    end
endmodule
