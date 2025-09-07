module ge_p2_dbl (
  input  signed [319:0] p_X, // Field X of ge_p2 (p)
  input  signed [319:0] p_Y, // Field Y of ge_p2 (p)
  input  signed [319:0] p_Z, // Field Z of ge_p2 (p)
  output signed [319:0] r_X, // Field X of ge_p1p1 (r)
  output signed [319:0] r_Y, // Field Y of ge_p1p1 (r)
  output signed [319:0] r_Z, // Field Z of ge_p1p1 (r)
  output signed [319:0] r_T  // Field T of ge_p1p1 (r)
);

  // Intermediate signals for the arithmetic operations.
  wire  [319:0] XX, YY, B, A, AA;

  // Compute XX = pX^2 using the fe_sq module.
  fe_sq fe_sq_inst1 (
    .f(p_X), 
    .h(XX));

  // Compute YY = pY^2 using the fe_sq module.
  fe_sq fe_sq_inst2 (
    .f(p_Y),
    .h(YY));

  // Compute B = 2*(pZ^2) using the fe_sq2 module.
  fe_sq2 fe_sq2_inst (
    .f(p_Z),
    .h(B));

  // Compute A = pX + pY using the fe_add module.
  fe_add fe_add_inst1 (
    .f(p_X), 
    .g(p_Y), 
    .h(A));

  // Compute AA = A^2 using the fe_sq module.
  fe_sq fe_sq_inst3 (
    .f(A), 
    .h(AA));

  // Compute rY = YY + XX.
  fe_add fe_add_inst2 (
    .f(YY), 
    .g(XX), 
    .h(r_Y));

  // Compute rZ = YY - XX.
  fe_sub fe_sub_inst1 (
    .f(YY), 
    .g(XX), 
    .h(r_Z));

  // Compute rX = AA - rY.
  fe_sub fe_sub_inst2 (
    .f(AA), 
    .g(r_Y), 
    .h(r_X));

  // Compute rT = B - rZ.
  fe_sub fe_sub_inst3 (
    .f(B), 
    .g(r_Z), 
    .h(r_T));


endmodule
