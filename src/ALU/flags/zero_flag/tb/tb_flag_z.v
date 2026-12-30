module tb_flag_z;
    reg [3:0] y;
    wire z;
    reg expected;
    integer i; 
    integer errors;

    flag_z dut (.y(y), .z(z));

    initial begin
        errors = 0;
        for (i = 0; i < 16; i = i + 1) begin
            y = i;
            expected = (i == 0);   // 0일 때만 1
            #1;
            $display("y=%b Z=%b", y, z);
            if (z !== expected) errors = errors + 1;
        end
        if (errors == 0) $display("ALL PASS: 16 cases");
        else             $display("FAIL: errors = %0d", errors);
        $finish;
    end
endmodule