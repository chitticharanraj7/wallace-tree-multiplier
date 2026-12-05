//============================================================================
// proposed.v   (PROPOSED architecture)
//
// 8x8 unsigned Wallace tree multiplier (combinational), based on:
//   N. Sureka et al., "An Efficient High Speed Wallace Tree Multiplier"
//
//   1) AND array                      -> 64 partial-product bits
//   2) Stage 1: 5:2 compressors (+ a few full/half adders and one 4:2)
//   3) Stage 2: 4:2 compressors       -> two rows left
//   4) Final addition: 16-bit carry select adder (4-bit blocks)
//
// Self-contained: includes every sub-module it needs.
// Plain Verilog-2001, no SystemVerilog.
//============================================================================

`timescale 1ns/1ps
module proposed (
    input  wire [7:0]  a,      // multiplicand (unsigned)
    input  wire [7:0]  b,      // multiplier   (unsigned)
    output wire [15:0] p       // product = a * b
);

    //------------------------------------------------------------------
    // 1) AND array: pp[8*i + j] = a[j] & b[i]  (weight 2^(i+j))
    //------------------------------------------------------------------
    wire [63:0] pp;
    genvar gi, gj;
    generate
        for (gi = 0; gi < 8; gi = gi + 1) begin : g_row
            for (gj = 0; gj < 8; gj = gj + 1) begin : g_col
                assign pp[7*gi + (gi + gj)] = a[gj] & b[gi];
            end
        end
    endgenerate

    //------------------------------------------------------------------
    // 2) STAGE 1
    //    s_c  = compressor sum   (column c)
    //    cy_c = compressor carry (goes to column c+1)
    //    o1_c, o2_c = chain outputs COUT1 / COUT2 (go to column c+1's
    //                 compressor as CIN / CIN2)
    //------------------------------------------------------------------
    wire s4, cy4, o1_4, o2_4;
    wire s5, cy5, o1_5, o2_5;
    wire s6, cy6, o1_6, o2_6;
    wire s7, cy7, o1_7, o2_7;
    wire s8, cy8, o1_8, o2_8;
    wire s9, cy9, o1_9, o2_9;
    wire s10, cy10, o1_10, o2_10;
    wire s11, cy11, k11;                 // 4:2 in column 11
    wire fs7, fc7;                       // full adder, column 7
    wire hs8, hc8;                       // half adder, column 8
    wire fs12, fc12;                     // full adder, column 12

    // column 4 : 5 bits -> one 5:2 (start of chain, CIN = CIN2 = 0)
    compressor_5_2 u1_c4  (.x1(pp[4]),  .x2(pp[11]), .x3(pp[18]), .x4(pp[25]), .x5(pp[32]),
                           .cin(1'b0),  .cin2(1'b0),
                           .sum(s4),  .carry(cy4),  .cout1(o1_4),  .cout2(o2_4));
    // column 5 : 6 bits -> 5:2 + 1 left over (pp[40])
    compressor_5_2 u1_c5  (.x1(pp[5]),  .x2(pp[12]), .x3(pp[19]), .x4(pp[26]), .x5(pp[33]),
                           .cin(o1_4),  .cin2(o2_4),
                           .sum(s5),  .carry(cy5),  .cout1(o1_5),  .cout2(o2_5));
    // column 6 : 7 bits -> 5:2 + 2 left over (pp[41], pp[48])
    compressor_5_2 u1_c6  (.x1(pp[6]),  .x2(pp[13]), .x3(pp[20]), .x4(pp[27]), .x5(pp[34]),
                           .cin(o1_5),  .cin2(o2_5),
                           .sum(s6),  .carry(cy6),  .cout1(o1_6),  .cout2(o2_6));
    // column 7 : 8 bits -> 5:2 + full adder
    compressor_5_2 u1_c7  (.x1(pp[7]),  .x2(pp[14]), .x3(pp[21]), .x4(pp[28]), .x5(pp[35]),
                           .cin(o1_6),  .cin2(o2_6),
                           .sum(s7),  .carry(cy7),  .cout1(o1_7),  .cout2(o2_7));
    full_adder     u1_fa7 (.a(pp[42]), .b(pp[49]), .cin(pp[56]), .sum(fs7), .cout(fc7));
    // column 8 : 7 bits -> 5:2 + half adder
    compressor_5_2 u1_c8  (.x1(pp[15]), .x2(pp[22]), .x3(pp[29]), .x4(pp[36]), .x5(pp[43]),
                           .cin(o1_7),  .cin2(o2_7),
                           .sum(s8),  .carry(cy8),  .cout1(o1_8),  .cout2(o2_8));
    half_adder     u1_ha8 (.a(pp[50]), .b(pp[57]), .sum(hs8), .cout(hc8));
    // column 9 : 6 bits -> 5:2 + 1 left over (pp[58])
    compressor_5_2 u1_c9  (.x1(pp[23]), .x2(pp[30]), .x3(pp[37]), .x4(pp[44]), .x5(pp[51]),
                           .cin(o1_8),  .cin2(o2_8),
                           .sum(s9),  .carry(cy9),  .cout1(o1_9),  .cout2(o2_9));
    // column 10 : 5 bits -> 5:2 (end of 5:2 chain)
    compressor_5_2 u1_c10 (.x1(pp[31]), .x2(pp[38]), .x3(pp[45]), .x4(pp[52]), .x5(pp[59]),
                           .cin(o1_9),  .cin2(o2_9),
                           .sum(s10), .carry(cy10), .cout1(o1_10), .cout2(o2_10));
    // column 11 : 4 bits -> 4:2, CIN taken from the 5:2 chain (o1_10)
    compressor_4_2 u1_c11 (.x1(pp[39]), .x2(pp[46]), .x3(pp[53]), .x4(pp[60]),
                           .cin(o1_10),
                           .sum(s11), .carry(cy11), .cout(k11));
    // column 12 : 3 bits -> full adder
    full_adder     u1_fa12(.a(pp[47]), .b(pp[54]), .cin(pp[61]), .sum(fs12), .cout(fc12));

    //------------------------------------------------------------------
    // 3) STAGE 2: chain of 4:2 compressors, columns 2..14
    //    t_c = sum, u_c = carry (to column c+1), m_c = COUT (to CIN of c+1)
    //------------------------------------------------------------------
    wire t2,  u2,  m2;
    wire t3,  u3,  m3;
    wire t4,  u4,  m4;
    wire t5,  u5,  m5;
    wire t6,  u6,  m6;
    wire t7,  u7,  m7;
    wire t8,  u8,  m8;
    wire t9,  u9,  m9;
    wire t10, u10, m10;
    wire t11, u11, m11;
    wire t12, u12, m12;
    wire t13, u13, m13;
    wire t14, u14, m14;

    compressor_4_2 u2_c2  (.x1(pp[2]),  .x2(pp[9]),  .x3(pp[16]), .x4(1'b0),
                           .cin(1'b0), .sum(t2),  .carry(u2),  .cout(m2));
    compressor_4_2 u2_c3  (.x1(pp[3]),  .x2(pp[10]), .x3(pp[17]), .x4(pp[24]),
                           .cin(m2),   .sum(t3),  .carry(u3),  .cout(m3));
    compressor_4_2 u2_c4  (.x1(s4),     .x2(1'b0),   .x3(1'b0),   .x4(1'b0),
                           .cin(m3),   .sum(t4),  .carry(u4),  .cout(m4));
    compressor_4_2 u2_c5  (.x1(s5),     .x2(pp[40]), .x3(cy4),    .x4(1'b0),
                           .cin(m4),   .sum(t5),  .carry(u5),  .cout(m5));
    compressor_4_2 u2_c6  (.x1(s6),     .x2(pp[41]), .x3(pp[48]), .x4(cy5),
                           .cin(m5),   .sum(t6),  .carry(u6),  .cout(m6));
    compressor_4_2 u2_c7  (.x1(s7),     .x2(fs7),    .x3(cy6),    .x4(1'b0),
                           .cin(m6),   .sum(t7),  .carry(u7),  .cout(m7));
    compressor_4_2 u2_c8  (.x1(s8),     .x2(hs8),    .x3(cy7),    .x4(fc7),
                           .cin(m7),   .sum(t8),  .carry(u8),  .cout(m8));
    compressor_4_2 u2_c9  (.x1(s9),     .x2(pp[58]), .x3(cy8),    .x4(hc8),
                           .cin(m8),   .sum(t9),  .carry(u9),  .cout(m9));
    compressor_4_2 u2_c10 (.x1(s10),    .x2(cy9),    .x3(1'b0),   .x4(1'b0),
                           .cin(m9),   .sum(t10), .carry(u10), .cout(m10));
    compressor_4_2 u2_c11 (.x1(s11),    .x2(cy10),   .x3(o2_10),  .x4(1'b0),
                           .cin(m10),  .sum(t11), .carry(u11), .cout(m11));
    compressor_4_2 u2_c12 (.x1(fs12),   .x2(cy11),   .x3(k11),    .x4(1'b0),
                           .cin(m11),  .sum(t12), .carry(u12), .cout(m12));
    compressor_4_2 u2_c13 (.x1(pp[55]), .x2(pp[62]), .x3(fc12),   .x4(1'b0),
                           .cin(m12),  .sum(t13), .carry(u13), .cout(m13));
    compressor_4_2 u2_c14 (.x1(pp[63]), .x2(1'b0),   .x3(1'b0),   .x4(1'b0),
                           .cin(m13),  .sum(t14), .carry(u14), .cout(m14));

    //------------------------------------------------------------------
    // 4) Two rows for the final adder
    //------------------------------------------------------------------
    wire [15:0] row_a, row_b;
    assign row_a = {u14, t14, t13, t12, t11, t10, t9, t8, t7, t6, t5, t4, t3, t2, pp[1], pp[0]};
    assign row_b = {m14, u13, u12, u11, u10, u9,  u8, u7, u6, u5, u4, u3, u2, 1'b0, pp[8], 1'b0};

    //------------------------------------------------------------------
    // 5) Final stage: 16-bit carry select adder
    //------------------------------------------------------------------
    carry_select_adder_16 u_csa (.a(row_a), .b(row_b), .sum(p));

endmodule

//----------------------------------------------------------------------------
// 4:2 compressor (Fig. 1 of the paper, multiplexer based)
//   x1+x2+x3+x4+cin = sum + 2*(carry + cout)
//----------------------------------------------------------------------------
module compressor_4_2 (
    input  wire x1, x2, x3, x4, cin,
    output wire sum, carry, cout
);
    wire x12   = x1 ^ x2;
    wire x34   = x3 ^ x4;
    wire x1234 = x12 ^ x34;

    assign cout  = x12   ? x3  : x1;
    assign sum   = x1234 ^ cin;
    assign carry = x1234 ? cin : x4;
endmodule


//----------------------------------------------------------------------------
// 5:2 compressor (Fig. 2 of the paper) = three full adders
//   x1+x2+x3+x4+x5+cin+cin2 = sum + 2*(carry + cout1 + cout2)
//----------------------------------------------------------------------------
module compressor_5_2 (
    input  wire x1, x2, x3, x4, x5, cin, cin2,
    output wire sum, carry, cout1, cout2
);
    wire s123 = x1 ^ x2 ^ x3;
    wire x45  = x4 ^ x5;
    wire s2   = x45 ^ cin;
    wire s12  = s123 ^ s2;

    assign cout1 = (x1 ^ x2) ? x3 : x1;
    assign cout2 = x45 ? cin : x4;
    assign sum   = s12 ^ cin2;
    assign carry = s12 ? cin2 : s123;
endmodule


//----------------------------------------------------------------------------
// Full adder / half adder
//----------------------------------------------------------------------------
module full_adder (
    input  wire a, b, cin,
    output wire sum, cout
);
    assign sum  = a ^ b ^ cin;
    assign cout = (a & b) | (b & cin) | (a & cin);
endmodule

module half_adder (
    input  wire a, b,
    output wire sum, cout
);
    assign sum  = a ^ b;
    assign cout = a & b;
endmodule


//----------------------------------------------------------------------------
// Parameterised ripple carry adder
//----------------------------------------------------------------------------
module ripple_adder #(parameter WIDTH = 4) (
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
            full_adder u_fa (.a(a[i]), .b(b[i]), .cin(c[i]), .sum(sum[i]), .cout(c[i+1]));
        end
    endgenerate
    assign cout = c[WIDTH];
endmodule


//----------------------------------------------------------------------------
// 4-bit incrementer (the "basic unit" Boolean equations in Section III)
//----------------------------------------------------------------------------
module incrementer_4 (
    input  wire [3:0] a,
    output wire [3:0] y,
    output wire       cout
);
    wire c1 = a[1] & a[0];     // C1
    wire c2 = a[2] & a[3];     // C2
    wire c3 = c1   & a[2];     // C3

    assign y[0] = ~a[0];       // B1
    assign y[1] = a[1] ^ a[0]; // B2
    assign y[2] = a[2] ^ c1;   // B3
    assign y[3] = a[3] ^ c3;   // B4
    assign cout = c1 & c2;     // C0 : parallel AND, no ripple
endmodule


//----------------------------------------------------------------------------
// Proposed 16-bit carry select adder (Fig. 3): 4-bit blocks.
//----------------------------------------------------------------------------
module carry_select_adder_16 (
    input  wire [15:0] a, b,
    output wire [15:0] sum
);
    wire [3:0] cb;             // carry out of block k

    // block 0 : plain ripple carry adder
    ripple_adder #(.WIDTH(4)) u_b0 (.a(a[3:0]), .b(b[3:0]), .cin(1'b0),
                                    .sum(sum[3:0]), .cout(cb[0]));

    genvar k;
    generate
        for (k = 1; k < 4; k = k + 1) begin : g_blk
            wire [3:0] s0, s1;
            wire       co0, ci, co1;

            ripple_adder #(.WIDTH(4)) u_rca (.a(a[4*k+3:4*k]), .b(b[4*k+3:4*k]),
                                             .cin(1'b0), .sum(s0), .cout(co0));
            incrementer_4 u_inc (.a(s0), .y(s1), .cout(ci));
            assign co1 = co0 | ci;

            assign sum[4*k+3:4*k] = cb[k-1] ? s1  : s0;
            assign cb[k]          = cb[k-1] ? co1 : co0;
        end
    endgenerate
endmodule
