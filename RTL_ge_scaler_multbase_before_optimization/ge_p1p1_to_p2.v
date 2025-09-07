module ge_p1p1_to_p2 (
  input  signed [319:0] p_X,
  input  signed [319:0] p_Y,
  input  signed [319:0] p_Z,
  input  signed [319:0] p_T,
  output signed [319:0] r_X,
  output signed [319:0] r_Y,
  output signed [319:0] r_Z
);

  // Instance for r->X = p->X * p->T
  fe_mul fe_mul_inst0 (
    .f(p_X),
    .g(p_T),
    .h(r_X)
  );

  // Instance for r->Y = p->Y * p->Z
  fe_mul fe_mul_inst1 (
    .f(p_Y),
    .g(p_Z),
    .h(r_Y)
  );

  // Instance for r->Z = p->Z * p->T
  fe_mul fe_mul_inst2 (
    .f(p_Z),
    .g(p_T),
    .h(r_Z)
  );

endmodule
