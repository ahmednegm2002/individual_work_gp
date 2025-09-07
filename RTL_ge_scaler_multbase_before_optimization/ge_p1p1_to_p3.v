module ge_p1p1_to_p3 (
  input signed  [319:0] p_X,
  input signed  [319:0] p_Y,
  input signed  [319:0] p_Z,
  input signed  [319:0] p_T,
  output signed  [319:0] r_X,
  output signed  [319:0] r_Y,
  output signed  [319:0] r_Z,
  output signed   [319:0] r_T
);


  fe_mul mul_X (
    .f(p_X),
    .g(p_T),
    .h(r_X)
);

fe_mul mul_Y (
    .f(p_Y),
    .g(p_Z),
    .h(r_Y)
);

fe_mul mul_Z (
    .f(p_Z),
    .g(p_T),
    .h(r_Z)
);

fe_mul mul_T (
    .f(p_X),
    .g(p_Y),
    .h(r_T)
);


endmodule
