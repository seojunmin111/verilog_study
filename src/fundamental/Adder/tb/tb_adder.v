module tb_adder;
//---------------반가산기---------------
    reg ha_a;
    reg ha_b;
    wire ha_s;
    wire ha_c;
//---------------전가산기---------------
    reg fa_a;
    reg fa_b;
    reg fa_cin;
    wire fa_s;
    wire fa_cout;
//---------------4비트 가산기---------------
    reg [3:0] a;
    reg [3:0] b;
    reg cin;
    wire [3:0] s;
    wire cout;
//---------------검사용 변수---------------
    integer i;          // 반복 횟수
    integer errors;     // 틀린 횟수
    reg [4:0] expected; // 정답 (최대 31 = 5비트)
//---------------회로 연결---------------
    half_adder dut_ha(.a(ha_a), .b(ha_b), .s(ha_s), .c(ha_c));
    full_adder dut_fa(.a(fa_a), .b(fa_b), .cin(fa_cin), .s(fa_s), .cout(fa_cout));
    adder_4bit dut_add(.a(a), .b(b), .cin(cin), .s(s), .cout(cout));
//---------------테스트---------------
    initial begin
        errors = 0;

        for(i=0; i < 4; i = i + 1) begin
            {ha_a, ha_b} = i;
            #10;
            expected = ha_a + ha_b;
            if({ha_c, ha_s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(HA): a=%b b=%b -> c =%b s=%b",
                         ha_a, ha_b, ha_c, ha_s);
            end
        end
    
        for(i = 0; i < 8; i = i + 1) begin
            {fa_a, fa_b, fa_cin} = i;
            #10;
            expected = fa_a + fa_b + fa_cin;
            if({fa_cout, fa_s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(FA): a=%b b=%b cin=%b -> cout =%b s=%b",
                         fa_a, fa_b, fa_cin, fa_cout, fa_s);
            end
        end

        for(i = 0; i < 512; i = i + 1) begin
            {cin, a, b} = i;
            #10;
            expected = a + b + cin;
            if({cout, s} !== expected) begin
                errors = errors + 1;
                $display("ERROR(4bit): a=%b b=%b cin=%b -> %d (expected %d)",
                         a, b, cin, {cout, s}, expected);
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