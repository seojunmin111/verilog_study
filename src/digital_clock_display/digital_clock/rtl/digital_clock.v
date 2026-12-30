module digital_clock(
    input clk,
    input rst,
    output reg [4:0] hour,
    output reg [5:0] min,
    output reg [5:0] sec
);
    wire sec_done;
    wire min_done;

    assign sec_done = (sec == 59);
    assign min_done = sec_done && (min == 59);
    
    //초카운터
    always @(posedge clk or posedge rst) begin
		if (rst)
				sec <= 0;
		else if (sec_done)
				sec <= 0;
		else 
				sec <= sec + 1;
    end

    // 분 카운터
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

    // 시 카운터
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