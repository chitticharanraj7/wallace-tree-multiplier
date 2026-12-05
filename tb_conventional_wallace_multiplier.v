//============================================================================
// tb_conventional_wallace_multiplier.v  (testbench for the CONVENTIONAL one)
// 6 input pairs checked against the '*' operator
//============================================================================
`timescale 1ns/1ps
`include "conventional_wallace_multiplier.v"
module tb_conventional_wallace_multiplier;

    reg  [7:0]  a, b;
    wire [15:0] p_conv;
    reg  [15:0] expected;

    integer errors;

    conventional_wallace_multiplier dut_conv (.a(a), .b(b), .p(p_conv));

    task check;
        input [7:0] ta;
        input [7:0] tb;
        begin
            a = ta;
            b = tb;
            expected = ta * tb;
            #10;
            if (p_conv === expected)
                $display("PASS  %3d x %3d = %5d  (conventional=%0d)",
                          ta, tb, expected, p_conv);
            else begin
                errors = errors + 1;
                $display("FAIL  %3d x %3d  expected=%0d  conventional=%0d",
                          ta, tb, expected, p_conv);
            end
        end
    endtask

    initial begin
        $dumpfile("wallace_conventional_tb.vcd");
        $dumpvars(0, tb_conventional_wallace_multiplier);

        errors = 0;
        a = 0; b = 0;
        #10;

        $display("----- Conventional Wallace multiplier test -----");
        check(8'd0,   8'd0);      // zero
        check(8'd1,   8'd255);    // identity
        check(8'd13,  8'd11);     // small values -> 143
        check(8'd100, 8'd200);    // mid-range    -> 20000
        check(8'd170, 8'd85);     // alternating bit pattern -> 14450
        check(8'd255, 8'd255);    // maximum      -> 65025

        $display("------------------------------------------------");
        $display("Errors : %0d", errors);
        if (errors == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

        #10;
        $finish;
    end

endmodule
