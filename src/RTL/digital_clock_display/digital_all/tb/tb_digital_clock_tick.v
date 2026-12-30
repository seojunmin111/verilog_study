module tb_digital_clock_tick;
    reg        clk;
    reg        rst;
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;
    integer    n;         // 지난 클럭 수
    integer    t;         // 지난 시간(초)
    integer    errors;

    // 시험에서는 5클럭 = 1초
    digital_clock_tick #(.MAX(5)) dut (.clk(clk), .rst(rst),
                                       .hour(hour), .min(min), .sec(sec));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        errors = 0;
        rst = 1; #12;
        rst = 0;

        for (n = 1; n <= 86405 * 5; n = n + 1) begin
            @(negedge clk);
            t = n / 5;

            if (sec  !== t % 60 ||
                min  !== (t / 60) % 60 ||
                hour !== (t / 3600) % 24) begin
                errors = errors + 1;
                if (errors <= 5)
                    $display("ERROR: n=%0d t=%0d  %0d:%0d:%0d", n, t, hour, min, sec);
            end
        end

        if (errors == 0) $display("ALL PASS: 1 day");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule
