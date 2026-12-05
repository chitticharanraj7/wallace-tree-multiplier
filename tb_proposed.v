//============================================================================
// tb_proposed.v  (testbench for the PROPOSED multiplier)
// 6 input pairs checked against the '*' operator
//============================================================================
`timescale 1ns/1ps
`include "proposed.v"
module tb_proposed;

    reg  [7:0]  a, b;
    wire [15:0] p_prop;
    reg  [15:0] expected;

    integer errors;

    proposed dut_prop (.a(a), .b(b), .p(p_prop));

    task check;
        input [7:0] ta;
        input [7:0] tb;
        begin
            a = ta;
            b = tb;
            expected = ta * tb;
            #10;
            if (p_prop === expected)
                $display("PASS  %3d x %3d = %5d  (proposed=%0d)",
                          ta, tb, expected, p_prop);
            else begin
                errors = errors + 1;
                $display("FAIL  %3d x %3d  expected=%0d  proposed=%0d",
                          ta, tb, expected, p_prop);
            end
        end
    endtask

    initial begin
        $dumpfile("wallace_proposed_tb.vcd");
        $dumpvars(0, tb_proposed);

        errors = 0;
        a = 0; b = 0;
        #10;

        $display("------- Proposed Wallace multiplier test -------");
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
