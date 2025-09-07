module fe_copy (
    input  wire signed [319:0] f,  // Input: 320-bit vector (10 x 32-bit signed integers)
    output wire signed [319:0] h   // Output: 320-bit vector (10 x 32-bit signed integers)
);
    // Combinatorial copy of the entire 320-bit vector
    assign h = f;                  // Direct assignment, no indexing needed
endmodule