module ge_madd(
    // Input port structure p (ge_p3)
    input signed [319:0] p_X,
    input signed [319:0] p_Y,
    input signed [319:0] p_Z,
    input signed [319:0] p_T,
    
    // Input port structure q (ge_cached)
    input signed [319:0] q_yplusx,
    input signed [319:0] q_yminusx,
    input signed [319:0] q_xy2d,
    
    // Output port structure r (ge_p1p1)
    output signed [319:0] r_X,
    output signed [319:0] r_Y,
    output signed [319:0] r_Z,
    output signed [319:0] r_T
);

    // Intermediate wires
    wire  [319:0] YpX1, YmX1;
    wire  [319:0] A, B, C;
    wire  [319:0] D;

    // YpX1 = Y1 + X1
    fe_add add_YpX1 (
    .f(p_Y), 
    .g(p_X), 
    .h(YpX1));
    
    // YmX1 = Y1 - X1
    fe_sub sub_YmX1 (
    .f(p_Y), 
    .g(p_X), 
    .h(YmX1));
    
    // A = YpX1 * YpX2
    fe_mul mul_A (
    .f(YpX1), 
    .g(q_yplusx), 
    .h(A));
    
    // B = YmX1 * YmX2
    fe_mul mul_B (
    .f(YmX1), 
    .g(q_yminusx), 
    .h(B));
    
    // C = T2d2 * T1
    fe_mul mul_C (
    .f(q_xy2d), 
    .g(p_T), 
    .h(C));
    
    
    // D = 2*p_Z
    fe_add add_D (
    .f(p_Z), 
    .g(p_Z), 
    .h(D));
    
    // X3 = A - B
    fe_sub sub_X3 (
    .f(A), 
    .g(B), 
    .h(r_X));
    
    // Y3 = A + B
    fe_add add_Y3 (
    .f(A), 
    .g(B), 
    .h(r_Y));
    
    // xy2d3 = D + C
    fe_add add_xy2d3 (
    .f(D), 
    .g(C), 
    .h(r_Z));
    
    // T3 = D - C
    fe_sub sub_T3 (
    .f(D), 
    .g(C), 
    .h(r_T));

endmodule