module tb_digital_clock;
    reg clk;
    reg rst;
    wire [4:0] hour;
    wire [5:0] min;
    wire [5:0] sec;
    integer t;  // 리셋 후 지난 시간(초)
    integer errors;

    digital_clock dut (.clk(clk), .rst(rst), .hour(hour), .min(min), .sec(sec));

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        errors = 0;
        rst = 1; #12;
        rst = 0;

        //하루(86400초) 보다 조금 더 돌리기
        for (t = 1; t <= 86405; t = t + 1) begin
            @(negedge clk);

            // 정답 비교
            if(sec !== t % 60 || min !== (t / 60) % 60 ||
                hour !== (t / 3600) % 24) begin
                errors = errors + 1;
                $display("ERROR: =%0d %0d:%0d:%0d", t, hour, min, sec);
            end

            //중요한 순간만 출력
            if( t == 59 || t == 60 || t == 3599 || t == 3600 ||
                t == 86399 || t == 86400)
               $display("t=%0d  %02d:%02d:%02d", t, hour, min, sec);
        end

        if (errors == 0) $display("ALL PASS: 1 day");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule