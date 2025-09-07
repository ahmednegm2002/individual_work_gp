`timescale 1ns/1ps

module tb_ge_double_scalarmult;

  // Clock, reset, and start signals.
  reg         clk;
  reg         reset;
  reg         start;

  // Inputs: scalars a and b (256 bits) and point A (ge_p3, 320 bits each)
  // Note: The C code treats the byte arrays as little-endian,
  // so we assign the reversed-order (LSB first) hex constants.
  reg [255:0] a;
  reg [255:0] b;
  reg signed[319:0] A_X, A_Y, A_Z, A_T;
  
  // Outputs: result in ge_p2 format and done flag.
  wire  signed[319:0] r_X, r_Y, r_Z;
  wire         done;

  // For testing and displaying individual 32-bit elements
  wire signed [31:0] r_X0, r_X1, r_X2, r_X3, r_X4, r_X5, r_X6, r_X7, r_X8, r_X9;
  wire signed [31:0] r_Y0, r_Y1, r_Y2, r_Y3, r_Y4, r_Y5, r_Y6, r_Y7, r_Y8, r_Y9;
  wire signed [31:0] r_Z0, r_Z1, r_Z2, r_Z3, r_Z4, r_Z5, r_Z6, r_Z7, r_Z8, r_Z9;
  

  
  // Map tr_Ze 320-bit output to individual 32-bit elements for testing
  assign r_Z0 = r_Z[31:0];
  assign r_Z1 = r_Z[63:32];
  assign r_Z2 = r_Z[95:64];
  assign r_Z3 = r_Z[127:96];
  assign r_Z4 = r_Z[159:128];
  assign r_Z5 = r_Z[191:160];
  assign r_Z6 = r_Z[223:192];
  assign r_Z7 = r_Z[255:224];
  assign r_Z8 = r_Z[287:256];
  assign r_Z9 = r_Z[319:288];
  
  // Map tr_Ye 320-bit output to individual 32-bit elements for testing
  assign r_Y0 = r_Y[31:0];
  assign r_Y1 = r_Y[63:32];
  assign r_Y2 = r_Y[95:64];
  assign r_Y3 = r_Y[127:96];
  assign r_Y4 = r_Y[159:128];
  assign r_Y5 = r_Y[191:160];
  assign r_Y6 = r_Y[223:192];
  assign r_Y7 = r_Y[255:224];
  assign r_Y8 = r_Y[287:256];
  assign r_Y9 = r_Y[319:288];
  
  // Map tr_Xe 320-bit output to individual 32-bit elements for testing
  assign r_X0 = r_X[31:0];
  assign r_X1 = r_X[63:32];
  assign r_X2 = r_X[95:64];
  assign r_X3 = r_X[127:96];
  assign r_X4 = r_X[159:128];
  assign r_X5 = r_X[191:160];
  assign r_X6 = r_X[223:192];
  assign r_X7 = r_X[255:224];
  assign r_X8 = r_X[287:256];
  assign r_X9 = r_X[319:288];


  
  // Instantiate the device under test (DUT)
  ge_double_scalarmult dut (
    .clk(clk),
    .reset(reset),
    .start(start),
    .a(a),
    .b(b),
    .A_X(A_X),
    .A_Y(A_Y),
    .A_Z(A_Z),
    .A_T(A_T),
    .r_X(r_X),
    .r_Y(r_Y),
    .r_Z(r_Z),
    .done(done)
  );
  
  // Clock generation: 10 ns period.
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  
  // Test stimulus: assign inputs in the same order as in the C code.
  initial begin
    // Initialize control signals.

    $display("///////////////////////////////////TEST CASE 1///////////////////////////////////");

    reset = 0;
    start = 0;
    
    repeat(5) @(negedge clk);
    reset = 1;  // Release reset.
    repeat(5) @(negedge clk);

    // Assign scalars in little-endian order:
    // Reversed byte order from the original (big-endian) hexadecimal strings.
    a = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
    ///////dd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98
    b = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;
    
    // For point A (ge_p3) the C code uses:
    // A.X = {0,0,...,0}  (320 bits of 0)
    // A.Y = {1,0,...,0}  => reversed, the 1 becomes the most significant byte.
    // A.Z = {1,0,...,0}  => same as A.Y.
    // A.T = {0,...,0}
    A_X = { 
      -32'd358, 32'd622, -32'd235,
      -32'd871, 32'd209, 32'd124,
      -32'd73, -32'd313, 32'd465,
      -32'd669
    };

A_Y = { 
      32'd977, -32'd8, -32'd527,
      -32'd723, -32'd591, -32'd262,
      -32'd349, 32'd92, 32'd455,
      -32'd606
    };

A_Z = { 
      32'd977, -32'd8, -32'd527,
      -32'd723, -32'd591, -32'd262,
      -32'd349, 32'd92, 32'd455,
      -32'd606
    };

A_T = { 
      32'd147, 32'd516, 32'd922,
      -32'd36, 32'd183, -32'd811,
      -32'd740, -32'd384, -32'd612,
      32'd623
    };

    
    // Apply reset and pulse the start signal.
 
    start = 1;
   @(negedge clk);
    start = 0;
    
    // Wait for the done signal from the DUT.
    @(posedge done);
    @(negedge clk);

   $display("EXPECTED RESULTS: r.X: 18281773 -8401540 -26881857 -14929505 -21457783 -6810394 -25915769 1954823 26077269 -16096998
r.Y: -6199351 10849362 -21450178 -13348476 -2977477 -10439651 398084 12076190 -22836802 14682371
r.Z: 21264594 -9216722 24617622 -8180819 -22398798 -15670140 25021929 3252879 29006582 8467270");

   $display("output from RTL :");

    $display("Computed r_X: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_X0), $signed(r_X1), $signed(r_X2), $signed(r_X3), 
         $signed(r_X4), $signed(r_X5), $signed(r_X6), $signed(r_X7), 
         $signed(r_X8), $signed(r_X9));
    $display("Computed r_Y: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Y0), $signed(r_Y1), $signed(r_Y2), $signed(r_Y3), 
         $signed(r_Y4), $signed(r_Y5), $signed(r_Y6), $signed(r_Y7), 
         $signed(r_Y8), $signed(r_Y9));

    $display("Computed r_Z: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Z0), $signed(r_Z1), $signed(r_Z2), $signed(r_Z3), 
         $signed(r_Z4), $signed(r_Z5), $signed(r_Z6), $signed(r_Z7), 
         $signed(r_Z8), $signed(r_Z9));
/////////////////////////////////////////////////////////////////////////

$display("///////////////////////////////////TEST CASE 2///////////////////////////////////");
// Assign scalars in little-endian order:
  
    // Reversed byte order from the original (big-endian) hexadecimal strings.
    a = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
    ///////dd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98
    b = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;
    
    // For point A (ge_p3) the C code uses:
    // A.X = {0,0,...,0}  (320 bits of 0)
    // A.Y = {1,0,...,0}  => reversed, the 1 becomes the most significant byte.
    // A.Z = {1,0,...,0}  => same as A.Y.
    // A.T = {0,...,0}
    A_X = 320'h0;
    A_Y = {288'd0, 32'd1}; // Initialize Y to 1;
    A_Z = {288'd0, 32'd1}; // Initialize Y to 1;
    A_T = 320'h0;
    
    // Apply reset and pulse the start signal.
 
    start = 1;
   @(negedge clk);
    start = 0;
    
    // Wait for the done signal from the DUT.
    @(posedge done);
    @(negedge clk);

 
  
    $display("Computed r_X: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_X0), $signed(r_X1), $signed(r_X2), $signed(r_X3), 
         $signed(r_X4), $signed(r_X5), $signed(r_X6), $signed(r_X7), 
         $signed(r_X8), $signed(r_X9));
    $display("Computed r_Y: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Y0), $signed(r_Y1), $signed(r_Y2), $signed(r_Y3), 
         $signed(r_Y4), $signed(r_Y5), $signed(r_Y6), $signed(r_Y7), 
         $signed(r_Y8), $signed(r_Y9));

    $display("Computed r_Z: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Z0), $signed(r_Z1), $signed(r_Z2), $signed(r_Z3), 
         $signed(r_Z4), $signed(r_Z5), $signed(r_Z6), $signed(r_Z7), 
         $signed(r_Z8), $signed(r_Z9));
/////////////////////////////////////////////////////////////////////////

 $display("///////////////////////////////////TEST CASE 3///////////////////////////////////");

    

    // Assign scalars in little-endian order:
    // Reversed byte order from the original (big-endian) hexadecimal strings.
    a = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
    ///////dd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98
    b = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;
    
    // For point A (ge_p3) the C code uses:
    // A.X = {0,0,...,0}  (320 bits of 0)
    // A.Y = {1,0,...,0}  => reversed, the 1 becomes the most significant byte.
    // A.Z = {1,0,...,0}  => same as A.Y.
    // A.T = {0,...,0}
    A_X = { 
      -32'd1000, 32'd900, -32'd800,
      32'd700, -32'd600, 32'd500,
      -32'd400, 32'd300, -32'd200,
      32'd100
    };

A_Y = { 
      32'd950, -32'd850, 32'd750,
      -32'd650, 32'd550, -32'd450,
      32'd350, -32'd250, 32'd150,
      -32'd50
    };

A_Z = { 
      -32'd100, 32'd90, -32'd80,
      32'd70, -32'd60, 32'd50,
      -32'd40, 32'd30, -32'd20,
      32'd10
    };

A_T = { 
      32'd105, -32'd95, 32'd85,
      -32'd75, 32'd65, -32'd55,
      32'd45, -32'd35, 32'd25,
      -32'd15
    };


    
    // Apply reset and pulse the start signal.
 
    start = 1;
   @(negedge clk);
    start = 0;
    
    // Wait for the done signal from the DUT.
    @(posedge done);
    @(negedge clk);

   $display("EXPECTED RESULTS: r.X: -10572550 10176418 2048809 -10269589 15077179 -2420930 -31340259 14058549 -3648157 -5232294
r.Y: -31233887 -15095140 3754828 -13628330 -14281239 -1829870 23523199 13328202 -2622835 -8909411
r.Z: 32780709 -12989358 16214653 -3523932 -14797721 14863971 -1513617 -10981923 24794942 14309188");

   $display("output from RTL :");

    $display("Computed r_X: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_X0), $signed(r_X1), $signed(r_X2), $signed(r_X3), 
         $signed(r_X4), $signed(r_X5), $signed(r_X6), $signed(r_X7), 
         $signed(r_X8), $signed(r_X9));
    $display("Computed r_Y: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Y0), $signed(r_Y1), $signed(r_Y2), $signed(r_Y3), 
         $signed(r_Y4), $signed(r_Y5), $signed(r_Y6), $signed(r_Y7), 
         $signed(r_Y8), $signed(r_Y9));

    $display("Computed r_Z: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Z0), $signed(r_Z1), $signed(r_Z2), $signed(r_Z3), 
         $signed(r_Z4), $signed(r_Z5), $signed(r_Z6), $signed(r_Z7), 
         $signed(r_Z8), $signed(r_Z9));
/////////////////////////////////////////////////////////////////////////
/////////////////////////////////////////////////////////////////////////

 $display("///////////////////////////////////TEST CASE 4///////////////////////////////////");


    // Assign scalars in little-endian order:
    // Reversed byte order from the original (big-endian) hexadecimal strings.
    a = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
    ///////dd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98
    b = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;
    
    // For point A (ge_p3) the C code uses:
    // A.X = {0,0,...,0}  (320 bits of 0)
    // A.Y = {1,0,...,0}  => reversed, the 1 becomes the most significant byte.
    // A.Z = {1,0,...,0}  => same as A.Y.
    // A.T = {0,...,0}
A_X = { 
      32'd1, 32'd1, 32'd1,
      32'd1, 32'd1, 32'd1,
      32'd1, 32'd1, 32'd1,
      32'd1
    };

A_Y = { 
      32'd2, 32'd2, 32'd2,
      32'd2, 32'd2, 32'd2,
      32'd2, 32'd2, 32'd2,
      32'd2
    };

A_Z = { 
      32'd3, 32'd3, 32'd3,
      32'd3, 32'd3, 32'd3,
      32'd3, 32'd3, 32'd3,
      32'd3
    };

A_T = { 
      32'd4, 32'd4, 32'd4,
      32'd4, 32'd4, 32'd4,
      32'd4, 32'd4, 32'd4,
      32'd4
    };


    
    // Apply reset and pulse the start signal.
 
    start = 1;
   @(negedge clk);
    start = 0;
    
    // Wait for the done signal from the DUT.
    @(posedge done);
    @(negedge clk);

   $display("EXPECTED RESULTS: r.X: -6181758 15526509 -16911023 -6471968 -20625717 4324924 -31576947 2857221 -9604791 -13460497
r.Y: -23256924 12875725 30825880 15270370 -21396392 -12164547 -13174678 -9368249 -3987660 -13394569
r.Z: 30800605 5376451 8977939 8472388 -14735766 -12581234 30093110 1741961 28117221 -4198508");

   $display("output from RTL :");

    $display("Computed r_X: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_X0), $signed(r_X1), $signed(r_X2), $signed(r_X3), 
         $signed(r_X4), $signed(r_X5), $signed(r_X6), $signed(r_X7), 
         $signed(r_X8), $signed(r_X9));
    $display("Computed r_Y: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Y0), $signed(r_Y1), $signed(r_Y2), $signed(r_Y3), 
         $signed(r_Y4), $signed(r_Y5), $signed(r_Y6), $signed(r_Y7), 
         $signed(r_Y8), $signed(r_Y9));

    $display("Computed r_Z: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Z0), $signed(r_Z1), $signed(r_Z2), $signed(r_Z3), 
         $signed(r_Z4), $signed(r_Z5), $signed(r_Z6), $signed(r_Z7), 
         $signed(r_Z8), $signed(r_Z9));
/////////////////////////////////////////////////////////////////////////

/////////////////////////////////////////////////////////////////////////

 $display("///////////////////////////////////TEST CASE 5///////////////////////////////////");

    

    // Assign scalars in little-endian order:
    // Reversed byte order from the original (big-endian) hexadecimal strings.
    a = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
    ///////dd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98
    b = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;
    
    // For point A (ge_p3) the C code uses:
    // A.X = {0,0,...,0}  (320 bits of 0)
    // A.Y = {1,0,...,0}  => reversed, the 1 becomes the most significant byte.
    // A.Z = {1,0,...,0}  => same as A.Y.
    // A.T = {0,...,0}
    A_X = { 
      32'd100, -32'd90, 32'd80,
      -32'd70, 32'd60, -32'd50,
      32'd40, -32'd30, 32'd20,
      -32'd10
    };

A_Y = { 
      -32'd95, 32'd85, -32'd75,
      32'd65, -32'd55, 32'd45,
      -32'd35, 32'd25, -32'd15,
      32'd5
    };

A_Z = { 
      32'd110, 32'd99, 32'd88,
      32'd77, 32'd66, 32'd55,
      32'd44, 32'd33, 32'd22,
      32'd11
    };

A_T = { 
      -32'd110, -32'd99, -32'd88,
      -32'd77, -32'd66, -32'd55,
      -32'd44, -32'd33, -32'd22,
      -32'd11
    };


    
    // Apply reset and pulse the start signal.
 
    start = 1;
   @(negedge clk);
    start = 0;
    
    // Wait for the done signal from the DUT.
    @(posedge done);
    @(negedge clk);

   $display("EXPECTED RESULTS: r.X: 14069489 14041734 168613 3074555 -15638134 -13354830 -32020405 -390706 -32516197 8093688
r.Y: -32752141 10056514 24325117 -2158052 -32982646 -1235175 24994971 -656509 25892756 -2499316
r.Z: -4200093 15774772 -22617034 6160386 -27208985 -5153659 -26388142 -10345936 -955988 391624");

   $display("output from RTL :");

    $display("Computed r_X: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_X0), $signed(r_X1), $signed(r_X2), $signed(r_X3), 
         $signed(r_X4), $signed(r_X5), $signed(r_X6), $signed(r_X7), 
         $signed(r_X8), $signed(r_X9));
    $display("Computed r_Y: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Y0), $signed(r_Y1), $signed(r_Y2), $signed(r_Y3), 
         $signed(r_Y4), $signed(r_Y5), $signed(r_Y6), $signed(r_Y7), 
         $signed(r_Y8), $signed(r_Y9));

    $display("Computed r_Z: %d %d %d %d %d %d %d %d %d %d", 
             $signed(r_Z0), $signed(r_Z1), $signed(r_Z2), $signed(r_Z3), 
         $signed(r_Z4), $signed(r_Z5), $signed(r_Z6), $signed(r_Z7), 
         $signed(r_Z8), $signed(r_Z9));
/////////////////////////////////////////////////////////////////////////

   #10 $stop;
  end
  
endmodule
