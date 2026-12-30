module traffic_light (
    input clk,
    input rst,
    output reg red,
    output reg yellow,
    output reg green
);
    // 1. 상태 지정
    localparam RED = 2'b00;
    localparam GREEN = 2'b01;
    localparam YELLOW = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;
    reg [2:0] cnt;
    reg [2:0] limit;
    wire done;

    // 상태 기억
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= RED;
        else
            state <= next_state;
    end
    
    // 2. 화살표 case문으로
    always @(*) begin
        case (state)
		    RED: if (done) next_state = GREEN;
			     else next_state = RED;
		    GREEN: if (done) next_state = YELLOW;
			        else next_state = GREEN;
    		YELLOW: if (done) next_state = RED;
	    		    else next_state = YELLOW;
		    default: next_state = RED;
	    endcase
    end

    // 3. 시간을 세는 카운터
    always @(*) begin
	    	case (state)
				RED: limit = 3'd5;
				GREEN: limit = 3'd5;
				YELLOW: limit = 3'd2;
				default: limit = 3'd5;
		endcase
    end

    assign done = (cnt == limit - 1);

    always @(posedge clk or posedge rst) begin
		if (rst)
				cnt <= 3'd0;
		else if (done)
				cnt <= 3'd0;  // 시간이 다 됐으면
		else
				cnt <= cnt + 1; // 시간이 아직 안 됐으면
end

    // 4. 상태별로 불 켜기
    always @(*) begin
		case (state)
				RED: {red, yellow, green} = 3'b100;
				GREEN: {red, yellow, green} = 3'b001;
				YELLOW: {red, yellow, green} = 3'b010;
				default: {red, yellow, green} = 3'b100;
		endcase
    end
endmodule