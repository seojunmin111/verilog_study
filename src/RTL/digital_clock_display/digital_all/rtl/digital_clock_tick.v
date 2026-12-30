module digital_clock_tick #(
    parameter MAX = 100_000_000
)(
    input            clk,
    input            rst,
    output reg [4:0] hour,
    output reg [5:0] min,
    output reg [5:0] sec
);
    wire tick;
    wire sec_done;
    wire min_done;

    // 1초마다 한 번 1이 되는 신호
    tick_1s #(.MAX(MAX)) u_tick (.clk(clk), .rst(rst), .tick(tick));

    assign sec_done = tick     && (sec == 59);
    assign min_done = sec_done && (min == 59);

    // 초: 1초가 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            sec <= 0;
        else if (tick) begin
            if (sec == 59)
                sec <= 0;
            else
                sec <= sec + 1;
        end
    end

    // 분: 1분이 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            min <= 0;
        else if (sec_done) begin
            if (min == 59)
                min <= 0;
            else
                min <= min + 1;
        end
    end

    // 시: 1시간이 지났을 때만
    always @(posedge clk or posedge rst) begin
        if (rst)
            hour <= 0;
        else if (min_done) begin
            if (hour == 23)
                hour <= 0;
            else
                hour <= hour + 1;
        end
    end
endmodule