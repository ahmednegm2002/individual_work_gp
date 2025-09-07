// This module implements field element multiplication
// corresponding to the C code in fe_mult.c.
// It computes h = f * g, where f, g, and h are arrays of 10 elements,
// each a 32-bit signed integer. The multiplication uses a schoolbook
// algorithm with precomputed multiples and a multi‐stage carry propagation.
module fe_mul (
    // Inputs: f and g as 320-bit vectors (10 × 32-bit elements each)
    input  signed [319:0] f,
    input  signed [319:0] g,
    // Output: result h as 320-bit vector (10 × 32-bit elements)
    output  signed [319:0] h
);


function  signed [63:0] SHL64;
  input signed [63:0] s;
  input [5:0] lshift; 
  reg [63:0] unsigned_s;
  begin
    unsigned_s = s;
    SHL64 = (unsigned_s << lshift);
    end
endfunction

  // Extract individual 32-bit elements from the 320-bit inputs
  wire signed [31:0] f0, f1, f2, f3, f4, f5, f6, f7, f8, f9;
  wire signed [31:0] g0, g1, g2, g3, g4, g5, g6, g7, g8, g9;
  
  // Map the 320-bit input to individual 32-bit elements
  assign f0 = f[31:0];
  assign f1 = f[63:32];
  assign f2 = f[95:64];
  assign f3 = f[127:96];
  assign f4 = f[159:128];
  assign f5 = f[191:160];
  assign f6 = f[223:192];
  assign f7 = f[255:224];
  assign f8 = f[287:256];
  assign f9 = f[319:288];
  
  assign g0 = g[31:0];
  assign g1 = g[63:32];
  assign g2 = g[95:64];
  assign g3 = g[127:96];
  assign g4 = g[159:128];
  assign g5 = g[191:160];
  assign g6 = g[223:192];
  assign g7 = g[255:224];
  assign g8 = g[287:256];
  assign g9 = g[319:288];


  // Internal combinational signals for intermediate results.
  // We use 64-bit signed registers to hold intermediate products and sums.
  reg signed [63:0] h0_c, h1_c, h2_c, h3_c, h4_c, h5_c, h6_c, h7_c, h8_c, h9_c;
  reg signed [63:0] carry0, carry1, carry2, carry3, carry4, carry5, carry6, carry7, carry8, carry9;

  // Precompute multiples: g_i_19 = 19*g[i]
  wire signed [31:0] g1_19 = 19 * g1;
  wire signed [31:0] g2_19 = 19 * g2;
  wire signed [31:0] g3_19 = 19 * g3;
  wire signed [31:0] g4_19 = 19 * g4;
  wire signed [31:0] g5_19 = 19 * g5;
  wire signed [31:0] g6_19 = 19 * g6;
  wire signed [31:0] g7_19 = 19 * g7;
  wire signed [31:0] g8_19 = 19 * g8;
  wire signed [31:0] g9_19 = 19 * g9;

  // Precompute doubles of f for some products.
  wire signed [31:0] f1_2 = 2 * f1;
  wire signed [31:0] f3_2 = 2 * f3;
  wire signed [31:0] f5_2 = 2 * f5;
  wire signed [31:0] f7_2 = 2 * f7;
  wire signed [31:0] f9_2 = 2 * f9;

  // Compute the many partial products.
  // (For clarity, we mirror the C code variable names.)
  wire signed [63:0] f0g0    = f0   * g0;
  wire signed [63:0] f0g1    = f0   * g1;
  wire signed [63:0] f0g2    = f0   * g2;
  wire signed [63:0] f0g3    = f0   * g3;
  wire signed [63:0] f0g4    = f0   * g4;
  wire signed [63:0] f0g5    = f0   * g5;
  wire signed [63:0] f0g6    = f0   * g6;
  wire signed [63:0] f0g7    = f0   * g7;
  wire signed [63:0] f0g8    = f0   * g8;
  wire signed [63:0] f0g9    = f0   * g9;

  wire signed [63:0] f1g0    = f1   * g0;
  wire signed [63:0] f1g1_2  = f1_2 * g1;
  wire signed [63:0] f1g2    = f1   * g2;
  wire signed [63:0] f1g3_2  = f1_2 * g3;
  wire signed [63:0] f1g4    = f1   * g4;
  wire signed [63:0] f1g5_2  = f1_2 * g5;
  wire signed [63:0] f1g6    = f1   * g6;
  wire signed [63:0] f1g7_2  = f1_2 * g7;
  wire signed [63:0] f1g8    = f1   * g8;
  wire signed [63:0] f1g9_38 = f1_2 * g9_19;

  wire signed [63:0] f2g0    = f2   * g0;
  wire signed [63:0] f2g1    = f2   * g1;
  wire signed [63:0] f2g2    = f2   * g2;
  wire signed [63:0] f2g3    = f2   * g3;
  wire signed [63:0] f2g4    = f2   * g4;
  wire signed [63:0] f2g5    = f2   * g5;
  wire signed [63:0] f2g6    = f2   * g6;
  wire signed [63:0] f2g7    = f2   * g7;
  wire signed [63:0] f2g8_19 = f2   * g8_19;
  wire signed [63:0] f2g9_19 = f2   * g9_19;

  wire signed [63:0] f3g0    = f3   * g0;
  wire signed [63:0] f3g1_2  = f3_2 * g1;
  wire signed [63:0] f3g2    = f3   * g2;
  wire signed [63:0] f3g3_2  = f3_2 * g3;
  wire signed [63:0] f3g4    = f3   * g4;
  wire signed [63:0] f3g5_2  = f3_2 * g5;
  wire signed [63:0] f3g6    = f3   * g6;
  wire signed [63:0] f3g7_38 = f3_2 * g7_19;
  wire signed [63:0] f3g8_19 = f3   * g8_19;
  wire signed [63:0] f3g9_38 = f3_2 * g9_19;

  wire signed [63:0] f4g0    = f4   * g0;
  wire signed [63:0] f4g1    = f4   * g1;
  wire signed [63:0] f4g2    = f4   * g2;
  wire signed [63:0] f4g3    = f4   * g3;
  wire signed [63:0] f4g4    = f4   * g4;
  wire signed [63:0] f4g5    = f4   * g5;
  wire signed [63:0] f4g6_19 = f4   * g6_19;
  wire signed [63:0] f4g7_19 = f4   * g7_19;
  wire signed [63:0] f4g8_19 = f4   * g8_19;
  wire signed [63:0] f4g9_19 = f4   * g9_19;

  wire signed [63:0] f5g0    = f5   * g0;
  wire signed [63:0] f5g1_2  = f5_2 * g1;
  wire signed [63:0] f5g2    = f5   * g2;
  wire signed [63:0] f5g3_2  = f5_2 * g3;
  wire signed [63:0] f5g4    = f5   * g4;
  wire signed [63:0] f5g5_38 = f5_2 * g5_19;
  wire signed [63:0] f5g6_19 = f5   * g6_19;
  wire signed [63:0] f5g7_38 = f5_2 * g7_19;
  wire signed [63:0] f5g8_19 = f5   * g8_19;
  wire signed [63:0] f5g9_38 = f5_2 * g9_19;

  wire signed [63:0] f6g0    = f6   * g0;
  wire signed [63:0] f6g1    = f6   * g1;
  wire signed [63:0] f6g2    = f6   * g2;
  wire signed [63:0] f6g3    = f6   * g3;
  wire signed [63:0] f6g4_19 = f6   * g4_19;
  wire signed [63:0] f6g5_19 = f6   * g5_19;
  wire signed [63:0] f6g6_19 = f6   * g6_19;
  wire signed [63:0] f6g7_19 = f6   * g7_19;
  wire signed [63:0] f6g8_19 = f6   * g8_19;
  wire signed [63:0] f6g9_19 = f6   * g9_19;

  wire signed [63:0] f7g0    = f7   * g0;
  wire signed [63:0] f7g1_2  = f7_2 * g1;
  wire signed [63:0] f7g2    = f7   * g2;
  wire signed [63:0] f7g3_38 = f7_2 * g3_19;
  wire signed [63:0] f7g4_19 = f7   * g4_19;
  wire signed [63:0] f7g5_38 = f7_2 * g5_19;
  wire signed [63:0] f7g6_19 = f7   * g6_19;
  wire signed [63:0] f7g7_38 = f7_2 * g7_19;
  wire signed [63:0] f7g8_19 = f7   * g8_19;
  wire signed [63:0] f7g9_38 = f7_2 * g9_19;

  wire signed [63:0] f8g0    = f8   * g0;
  wire signed [63:0] f8g1    = f8   * g1;
  wire signed [63:0] f8g2_19 = f8   * g2_19;
  wire signed [63:0] f8g3_19 = f8   * g3_19;
  wire signed [63:0] f8g4_19 = f8   * g4_19;
  wire signed [63:0] f8g5_19 = f8   * g5_19;
  wire signed [63:0] f8g6_19 = f8   * g6_19;
  wire signed [63:0] f8g7_19 = f8   * g7_19;
  wire signed [63:0] f8g8_19 = f8   * g8_19;
  wire signed [63:0] f8g9_19 = f8   * g9_19;

  wire signed [63:0] f9g0    = f9   * g0;
  wire signed [63:0] f9g1_38 = f9_2 * g1_19;
  wire signed [63:0] f9g2_19 = f9   * g2_19;
  wire signed [63:0] f9g3_38 = f9_2 * g3_19;
  wire signed [63:0] f9g4_19 = f9   * g4_19;
  wire signed [63:0] f9g5_38 = f9_2 * g5_19;
  wire signed [63:0] f9g6_19 = f9   * g6_19;
  wire signed [63:0] f9g7_38 = f9_2 * g7_19;
  wire signed [63:0] f9g8_19 = f9   * g8_19;
  wire signed [63:0] f9g9_38 = f9_2 * g9_19;

  // Combinational block: compute the h_i values and perform the carry propagation.
  // (The carry shifts mimic the C code: e.g. shifting by 26 or 25 bits.)
  always @(*) begin
    // Compute initial sums for h[0] ... h[9]
    h0_c = f0g0 + f1g9_38 + f2g8_19 + f3g7_38 + f4g6_19 +
           f5g5_38 + f6g4_19 + f7g3_38 + f8g2_19 + f9g1_38;
    h1_c = f0g1 + f1g0    + f2g9_19 + f3g8_19 + f4g7_19 +
           f5g6_19 + f6g5_19 + f7g4_19 + f8g3_19 + f9g2_19;
    h2_c = f0g2 + f1g1_2  + f2g0    + f3g9_38 + f4g8_19 +
           f5g7_38 + f6g6_19 + f7g5_38 + f8g4_19 + f9g3_38;
    h3_c = f0g3 + f1g2    + f2g1   + f3g0    + f4g9_19 +
           f5g8_19 + f6g7_19 + f7g6_19 + f8g5_19 + f9g4_19;
    h4_c = f0g4 + f1g3_2  + f2g2   + f3g1_2  + f4g0    +
           f5g9_38 + f6g8_19 + f7g7_38 + f8g6_19 + f9g5_38;
    h5_c = f0g5 + f1g4    + f2g3   + f3g2   + f4g1    +
           f5g0 + f6g9_19 + f7g8_19 + f8g7_19 + f9g6_19;
    h6_c = f0g6 + f1g5_2  + f2g4   + f3g3_2  + f4g2    +
           f5g1_2 + f6g0   + f7g9_38 + f8g8_19 + f9g7_38;
    h7_c = f0g7 + f1g6    + f2g5   + f3g4   + f4g3    +
           f5g2 + f6g1   + f7g0   + f8g9_19 + f9g8_19;
    h8_c = f0g8 + f1g7_2  + f2g6   + f3g5_2  + f4g4    +
           f5g3_2 + f6g2   + f7g1_2 + f8g0    + f9g9_38;
    h9_c = f0g9 + f1g8    + f2g7   + f3g6   + f4g5    +
           f5g4 + f6g3   + f7g2   + f8g1   + f9g0;
    
    // Carry propagation
    carry0 = (h0_c + (1 << 25)) >>>26;
    h1_c = h1_c + carry0;
    h0_c = h0_c - SHL64(carry0,26);

    carry4 = (h4_c + (1 << 25)) >>>26;
    h5_c = h5_c + carry4;
    h4_c = h4_c - SHL64(carry4,26);

    carry1 = (h1_c + (1 << 24)) >>>25;
    h2_c = h2_c + carry1;
    h1_c = h1_c - SHL64(carry1,25);

    carry5 = (h5_c + (1 << 24)) >>>25;
    h6_c = h6_c + carry5;
    h5_c = h5_c - SHL64(carry5,25);

    carry2 = (h2_c + (1 << 25)) >>>26;
    h3_c = h3_c + carry2;
    h2_c = h2_c - SHL64(carry2,26);

    carry6 = (h6_c + (1 << 25)) >>>26;
    h7_c = h7_c + carry6;
    h6_c = h6_c - SHL64(carry6,26);

    carry3 = (h3_c + (1 << 24)) >>>25;
    h4_c = h4_c + carry3;
    h3_c = h3_c - SHL64(carry3,25);

    carry7 = (h7_c + (1 << 24)) >>>25;
    h8_c = h8_c + carry7;
    h7_c = h7_c - SHL64(carry7,25);

    carry4 = (h4_c + (1 << 25)) >>>26;
    h5_c = h5_c + carry4;
    h4_c = h4_c - SHL64(carry4,26);

    carry8 = (h8_c + (1 << 25)) >>>26;
    h9_c = h9_c + carry8;
    h8_c = h8_c - SHL64(carry8,26);

    carry9 = (h9_c + (1 << 24)) >>>25;
    h0_c = h0_c + carry9 * 19;
    h9_c = h9_c - SHL64(carry9,25);

    carry0 = (h0_c + (1 << 25)) >>>26;
    h1_c = h1_c + carry0;
    h0_c = h0_c - SHL64(carry0,26);
  end

assign  h = {h9_c[31:0], h8_c[31:0], h7_c[31:0], h6_c[31:0], h5_c[31:0], 
              h4_c[31:0], h3_c[31:0], h2_c[31:0], h1_c[31:0], h0_c[31:0]};

endmodule
