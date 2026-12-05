//============================================================================
// conventional_wallace_multiplier.v   (CONVENTIONAL baseline)
//
// 8x8 unsigned Wallace tree multiplier (combinational):
//   1) AND array -> 8 shifted partial-product rows
//   2) Rows of 3:2 carry-save adders (full adders) -> two rows left
//   3) Final addition: 16-bit ripple carry adder
//
// Self-contained: helper modules are prefixed conv_ so this file can be
// compiled together with the proposed design without name clashes.
// Plain Verilog-2001, no SystemVerilog.
//============================================================================

`timescale 1ns/1ps

module conventional_wallace_multiplier (
    input  wire [7:0]  a,
    input  wire [7:0]  b,
    output wire [15:0] p
);
    // shifted partial-product rows
    wire [15:0] r0 = {8'b0, (a & {8{b[0]}})};
    wire [15:0] r1 = {7'b0, (a & {8{b[1]}}), 1'b0};
    wire [15:0] r2 = {6'b0, (a & {8{b[2]}}), 2'b0};
    wire [15:0] r3 = {5'b0, (a & {8{b[3]}}), 3'b0};
    wire [15:0] r4 = {4'b0, (a & {8{b[4]}}), 4'b0};
    wire [15:0] r5 = {3'b0, (a & {8{b[5]}}), 5'b0};
    wire [15:0] r6 = {2'b0, (a & {8{b[6]}}), 6'b0};
    wire [15:0] r7 = {1'b0, (a & {8{b[7]}}), 7'b0};

    wire [15:0] s1, c1, s2, c2, s3, c3, s4, c4, s5, c5, s6, c6;

    // level 1: 8 rows -> 6 rows
    conv_csa_row_16 u_l1a (.x(r0), .y(r1), .z(r2), .s(s1), .c(c1));
    conv_csa_row_16 u_l1b (.x(r3), .y(r4), .z(r5), .s(s2), .c(c2));
    // level 2: 6 rows (s1,c1,s2,c2,r6,r7) -> 4 rows
    conv_csa_row_16 u_l2a (.x(s1), .y(c1), .z(s2), .s(s3), .c(c3));
    conv_csa_row_16 u_l2b (.x(c2), .y(r6), .z(r7), .s(s4), .c(c4));
    // level 3: 4 rows (s3,c3,s4,c4) -> 3 rows
    conv_csa_row_16 u_l3  (.x(s3), .y(c3), .z(s4), .s(s5), .c(c5));
    // level 4: 3 rows (s5,c5,c4) -> 2 rows
    conv_csa_row_16 u_l4  (.x(s5), .y(c5), .z(c4), .s(s6), .c(c6));

    // final carry-propagate adder
    conv_ripple_adder #(.WIDTH(16)) u_rca (.a(s6), .b(c6), .cin(1'b0), .sum(p), .cout());
endmodule


//----------------------------------------------------------------------------
// 16-bit row of full adders (3:2 carry-save adder). c is already shifted.
//----------------------------------------------------------------------------
module conv_csa_row_16 (
    input  wire [15:0] x, y, z,
    output wire [15:0] s,
    output wire [15:0] c
);
    wire [15:0] co;
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : g_fa
            conv_full_adder u_fa (.a(x[i]), .b(y[i]), .cin(z[i]), .sum(s[i]), .cout(co[i]));
        end
    endgenerate
    assign c = {co[14:0], 1'b0};   // carry out of bit 15 is dropped (mod 2^16)
endmodule


//----------------------------------------------------------------------------
// Full adder
//----------------------------------------------------------------------------
module conv_full_adder (
    input  wire a, b, cin,
    output wire sum, cout
);
    assign sum  = a ^ b ^ cin;
    assign cout = (a & b) | (b & cin) | (a & cin);
endmodule


//----------------------------------------------------------------------------
// Parameterised ripple carry adder
//----------------------------------------------------------------------------
module conv_ripple_adder #(parameter WIDTH = 4) (
    input  wire [WIDTH-1:0] a, b,
    input  wire             cin,
    output wire [WIDTH-1:0] sum,
    output wire             cout
);
    wire [WIDTH:0] c;
    assign c[0] = cin;
    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : g_fa
            conv_full_adder u_fa (.a(a[i]), .b(b[i]), .cin(c[i]), .sum(sum[i]), .cout(c[i+1]));
        end
    endgenerate
    assign cout = c[WIDTH];
endmodule
