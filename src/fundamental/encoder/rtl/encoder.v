module encoder_4to2(
    input wire en,
    input wire [3:0] in,
    output reg [1:0] out,
    output reg valid
);
always @(*)begin
    if(!en) begin
        valid = 0;
        out = 0;
    end
    else begin
        if (in[3]) begin
            out = 2'b11;
            valid = 1;
        end
        else if (in[2]) begin
            out = 2'b10;
            valid = 1;
        end
        else if (in[1]) begin
            out = 2'b01;
            valid = 1;
        end
        else if (in[0]) begin
            out = 2'b00;
            valid = 1;
        end
        else begin
            out = 0;
            valid = 0;
        end
    end
end
endmodule
