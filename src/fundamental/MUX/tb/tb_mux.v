module tb_mux4;
    reg [3:0] d;      // 수정: 4비트 묶음으로 선언
    reg [1:0] sel;
    wire y;
    integer i;        // 반복 변수
    integer errors;   // 오류 개수

    mux4 dut (
        .d0(d[0]), .d1(d[1]), .d2(d[2]), .d3(d[3]),  // 수정
        .sel(sel), .y(y)
    );

    initial begin
        errors = 0;
        for (i = 0; i < 64; i = i + 1) begin  // 0부터 63까지 64번 반복
            {sel, d} = i;
            #10;
            if (y !== d[sel]) begin
                $display("ERROR: sel=%b d=%b y=%b", sel, d, y);  // 수정
                errors = errors + 1;
            end
        end
        $display("Test finished, errors = %0d", errors);
        $finish;
    end
endmodule