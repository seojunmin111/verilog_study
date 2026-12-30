module tb_subtractor;
//---------------반감산기---------------
    reg ha_a;
    reg ha_b;
    wire ha_d;
    wire ha_bo;
//---------------전감산기---------------
    reg fa_a;
    reg fa_b;
    reg fa_bin;
    wire fa_d;
    wire fa_bout;
//---------------4비트 감산기---------------
    reg [3:0] a;
    reg [3:0] b;
    reg bin;
    wire [3:0] d;
    wire bout;
//---------------검사용 변수---------------
    integer i;          // 반복 횟수
    integer errors;     // 틀린 횟수
    reg [4:0] expected; // 정답
//---------------회로 연결---------------
    half_sub dut_hs(.a(ha_a), .b(ha_b), .d(ha_d), .bo(ha_bo));
    full_sub dut_fs(.a(fa_a), .b(fa_b), .bin(fa_bin), .d(fa_d), .bout(fa_bout));
    sub_4bit dut_sub(.a(a), .b(b), .bin(bin), .d(d), .bout(bout));
//---------------테스트---------------
    initial begin
        errors = 0;

        for( i = 0; i < 4; i = i + 1) begin
            {ha_a, ha_b} = i;
            #10;
            expected = ha_a - ha_b;
            if({ha_bo, ha_d} !== expected[1:0]) begin
                errors = errors + 1;
                $display("ERROR(HS): a=%b b=%b -> b0=%b d=%b",
                         ha_a, ha_b, ha_bo, ha_d);
            end
        end

        for(i = 0; i < 8;  i = i + 1) begin
            {fa_a, fa_b, fa_bin} = i;
            #10; 
            expected = fa_a - fa_b - fa_bin;
            if({fa_bout, fa_d} !== expected[1:0]) begin
                errors = errors + 1;
                $display("ERROR(FS): a=%b b=%b bin=%b -> bout=%b d=%b",
                         fa_a, fa_b, fa_bin, fa_bout, fa_d);
            end
        end

        for (i = 0; i < 512; i = i + 1) begin
            {bin, a, b} = i;
            #10;
            expected = a - b - bin;
            if ({bout, d} !== expected) begin
                errors = errors + 1;
                $display("ERROR(4bit): a=%d b=%d bin=%b -> bout=%b d=%d",
                         a, b, bin, bout, d);
            end
        end
//---------------최종 결과---------------
        if (errors == 0)
            $display("PASS: All cases passed (4 + 8 + 512 = 524 cases)");
        else
            $display("FAIL: %0d errors found", errors);
        $finish;
    end
endmodule