`timescale 1ns/1ps

// Import DPI-C function
import "DPI-C" function void ge_double_scalarmult_dpi(
    input bit [255:0] a,
    input bit [255:0] b,
    input bit [319:0] A_X,
    input bit [319:0] A_Y,
    input bit [319:0] A_Z,
    input bit [319:0] A_T,
    output bit [319:0] r_X,
    output bit [319:0] r_Y,
    output bit [319:0] r_Z
);

module ge_double_scalarmult_dpi_tb;

    //---------------------------------------------------
    // Test Statistics
    //---------------------------------------------------
    int pass_count;
    int fail_count;
    int total_tests;

    //---------------------------------------------------
    // Clock Generation
    //---------------------------------------------------
    reg clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    //---------------------------------------------------
    // Control Signals
    //---------------------------------------------------
    reg  reset;
    reg  start;
    wire done;

    //---------------------------------------------------
    // Input Scalars (256 bits each)
    //---------------------------------------------------
    reg [255:0] a_scalar;
    reg [255:0] b_scalar;

    //---------------------------------------------------
    // Input Point A Coordinates (320 bits each)
    //---------------------------------------------------
    reg [319:0] A_X_result;
    reg [319:0] A_Y_result;
    reg [319:0] A_Z_result;
    reg [319:0] A_T_result;

    //---------------------------------------------------
    // RTL Output Signals
    //---------------------------------------------------
    // Full 320-bit outputs
    wire signed [319:0] r_X;
    wire signed [319:0] r_Y;
    wire signed [319:0] r_Z;

    // Individual 32-bit elements for display
    wire signed [31:0] r_X0, r_X1, r_X2, r_X3, r_X4, r_X5, r_X6, r_X7, r_X8, r_X9;
    wire signed [31:0] r_Y0, r_Y1, r_Y2, r_Y3, r_Y4, r_Y5, r_Y6, r_Y7, r_Y8, r_Y9;
    wire signed [31:0] r_Z0, r_Z1, r_Z2, r_Z3, r_Z4, r_Z5, r_Z6, r_Z7, r_Z8, r_Z9;

    //---------------------------------------------------
    // DPI-C Results
    //---------------------------------------------------
    reg [319:0] dpi_r_X;
    reg [319:0] dpi_r_Y;
    reg [319:0] dpi_r_Z;

    //---------------------------------------------------
    // Map RTL outputs to individual 32-bit elements
    //---------------------------------------------------
    // X coordinate mapping
    assign r_X0 = r_X[31:0];    assign r_X1 = r_X[63:32];
    assign r_X2 = r_X[95:64];   assign r_X3 = r_X[127:96];
    assign r_X4 = r_X[159:128]; assign r_X5 = r_X[191:160];
    assign r_X6 = r_X[223:192]; assign r_X7 = r_X[255:224];
    assign r_X8 = r_X[287:256]; assign r_X9 = r_X[319:288];

    // Y coordinate mapping
    assign r_Y0 = r_Y[31:0];    assign r_Y1 = r_Y[63:32];
    assign r_Y2 = r_Y[95:64];   assign r_Y3 = r_Y[127:96];
    assign r_Y4 = r_Y[159:128]; assign r_Y5 = r_Y[191:160];
    assign r_Y6 = r_Y[223:192]; assign r_Y7 = r_Y[255:224];
    assign r_Y8 = r_Y[287:256]; assign r_Y9 = r_Y[319:288];

    // Z coordinate mapping
    assign r_Z0 = r_Z[31:0];    assign r_Z1 = r_Z[63:32];
    assign r_Z2 = r_Z[95:64];   assign r_Z3 = r_Z[127:96];
    assign r_Z4 = r_Z[159:128]; assign r_Z5 = r_Z[191:160];
    assign r_Z6 = r_Z[223:192]; assign r_Z7 = r_Z[255:224];
    assign r_Z8 = r_Z[287:256]; assign r_Z9 = r_Z[319:288];

    //---------------------------------------------------
    // DUT Instantiation
    //---------------------------------------------------
    ge_double_scalarmult dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .done(done),
        .a(a_scalar),
        .b(b_scalar),
        .A_X(A_X_result),
        .A_Y(A_Y_result),
        .A_Z(A_Z_result),
        .A_T(A_T_result),
        .r_X(r_X),
        .r_Y(r_Y),
        .r_Z(r_Z)
    );

    //---------------------------------------------------
    // Test Tasks
    //---------------------------------------------------
    // Task to print results
    task print_results;
        input string test_case;
        begin
            $display("\n%s Results:", test_case);
            
            // Display RTL Output
            $display("RTL Output:");
            $display("r_X: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                r_X0, r_X1, r_X2, r_X3, r_X4, r_X5, r_X6, r_X7, r_X8, r_X9);
            $display("r_Y: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                r_Y0, r_Y1, r_Y2, r_Y3, r_Y4, r_Y5, r_Y6, r_Y7, r_Y8, r_Y9);
            $display("r_Z: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                r_Z0, r_Z1, r_Z2, r_Z3, r_Z4, r_Z5, r_Z6, r_Z7, r_Z8, r_Z9);

            // Display DPI-C Output
            $display("\nDPI-C Output:");
            $display("r_X: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                $signed(dpi_r_X[31:0]), $signed(dpi_r_X[63:32]), $signed(dpi_r_X[95:64]), $signed(dpi_r_X[127:96]),
                $signed(dpi_r_X[159:128]), $signed(dpi_r_X[191:160]), $signed(dpi_r_X[223:192]), $signed(dpi_r_X[255:224]),
                $signed(dpi_r_X[287:256]), $signed(dpi_r_X[319:288]));
            $display("r_Y: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                $signed(dpi_r_Y[31:0]), $signed(dpi_r_Y[63:32]), $signed(dpi_r_Y[95:64]), $signed(dpi_r_Y[127:96]),
                $signed(dpi_r_Y[159:128]), $signed(dpi_r_Y[191:160]), $signed(dpi_r_Y[223:192]), $signed(dpi_r_Y[255:224]),
                $signed(dpi_r_Y[287:256]), $signed(dpi_r_Y[319:288]));
            $display("r_Z: %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                $signed(dpi_r_Z[31:0]), $signed(dpi_r_Z[63:32]), $signed(dpi_r_Z[95:64]), $signed(dpi_r_Z[127:96]),
                $signed(dpi_r_Z[159:128]), $signed(dpi_r_Z[191:160]), $signed(dpi_r_Z[223:192]), $signed(dpi_r_Z[255:224]),
                $signed(dpi_r_Z[287:256]), $signed(dpi_r_Z[319:288]));
        end
    endtask

    // Task to print test summary
    task print_test_summary;
        begin
            $display("\n==================================================");
            $display("                 TEST SUMMARY                      ");
            $display("==================================================");
            $display("Total Tests Run : %0d", total_tests);
            $display("Tests Passed    : %0d", pass_count);
            $display("Tests Failed    : %0d", fail_count);
            $display("Pass Rate       : %0.2f%%", (pass_count * 100.0) / total_tests);
            $display("==================================================");
            
            if (fail_count == 0)
                $display("\nOVERALL TEST RESULT: PASS (All tests passed)");
            else
                $display("\nOVERALL TEST RESULT: FAIL (%0d test(s) failed)", fail_count);
            $display("==================================================\n");
        end
    endtask

    // Task to verify results
    task verify_results;
        input string test_case;
        begin
            total_tests = total_tests + 1;
            $display("\nVerifying %s results:", test_case);
            if (r_X0 == $signed(dpi_r_X[31:0]) && r_X1 == $signed(dpi_r_X[63:32]) && 
                r_X2 == $signed(dpi_r_X[95:64]) && r_X3 == $signed(dpi_r_X[127:96]) && 
                r_X4 == $signed(dpi_r_X[159:128]) && r_X5 == $signed(dpi_r_X[191:160]) &&
                r_X6 == $signed(dpi_r_X[223:192]) && r_X7 == $signed(dpi_r_X[255:224]) && 
                r_X8 == $signed(dpi_r_X[287:256]) && r_X9 == $signed(dpi_r_X[319:288]) &&
                r_Y0 == $signed(dpi_r_Y[31:0]) && r_Y1 == $signed(dpi_r_Y[63:32]) && 
                r_Y2 == $signed(dpi_r_Y[95:64]) && r_Y3 == $signed(dpi_r_Y[127:96]) && 
                r_Y4 == $signed(dpi_r_Y[159:128]) && r_Y5 == $signed(dpi_r_Y[191:160]) &&
                r_Y6 == $signed(dpi_r_Y[223:192]) && r_Y7 == $signed(dpi_r_Y[255:224]) && 
                r_Y8 == $signed(dpi_r_Y[287:256]) && r_Y9 == $signed(dpi_r_Y[319:288]) &&
                r_Z0 == $signed(dpi_r_Z[31:0]) && r_Z1 == $signed(dpi_r_Z[63:32]) && 
                r_Z2 == $signed(dpi_r_Z[95:64]) && r_Z3 == $signed(dpi_r_Z[127:96]) && 
                r_Z4 == $signed(dpi_r_Z[159:128]) && r_Z5 == $signed(dpi_r_Z[191:160]) &&
                r_Z6 == $signed(dpi_r_Z[223:192]) && r_Z7 == $signed(dpi_r_Z[255:224]) && 
                r_Z8 == $signed(dpi_r_Z[287:256]) && r_Z9 == $signed(dpi_r_Z[319:288])) begin
                $display("PASS: RTL and DPI-C results match!");
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: RTL and DPI-C results do not match!");
                fail_count = fail_count + 1;
            end
        end
    endtask

    //---------------------------------------------------
    // Test Stimulus
    //---------------------------------------------------
    initial begin
        // Initialize test counters
        pass_count = 0;
        fail_count = 0;
        total_tests = 0;

        // Test case 1: Non-zero input coordinates
        $display("\n///////////////////////////////////TEST CASE 1///////////////////////////////////");
        
        // Initialize and reset
        reset = 0;
        start = 0;
        repeat(5) @(negedge clk);
        reset = 1;
        repeat(5) @(negedge clk);

        // Assign scalars (little-endian)
        a_scalar = 256'hb5b5bdb62beb03d881b2d93b32dfe40defdabed21b2074e14fc30ae4d6e7f45a;
        b_scalar = 256'hdd8ee880e21435ac9c9be98a1726910cc3f8e12bf51c2d6265dff22fb0524d98;

        // Assign point A coordinates
        A_X_result = {
            -32'd358, 32'd622, -32'd235,
            -32'd871, 32'd209, 32'd124,
            -32'd73, -32'd313, 32'd465,
            -32'd669
        };

        A_Y_result = {
            32'd977, -32'd8, -32'd527,
            -32'd723, -32'd591, -32'd262,
            -32'd349, 32'd92, 32'd455,
            -32'd606
        };

        A_Z_result = {
            32'd977, -32'd8, -32'd527,
            -32'd723, -32'd591, -32'd262,
            -32'd349, 32'd92, 32'd455,
            -32'd606
        };

        A_T_result = {
            32'd147, 32'd516, 32'd922,
            -32'd36, 32'd183, -32'd811,
            -32'd740, -32'd384, -32'd612,
            32'd623
        };

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result, 
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 1");
        verify_results("Test Case 1");

        // Test case 2: Identity point
        $display("\n///////////////////////////////////TEST CASE 2///////////////////////////////////");

        // Set point A to identity point
        A_X_result = 320'h0;
        A_Y_result = {288'd0, 32'd1}; // Initialize Y to 1
        A_Z_result = {288'd0, 32'd1}; // Initialize Z to 1
        A_T_result = 320'h0;

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 2");
        verify_results("Test Case 2");

        // Test case 3: Alternating values
        $display("\n///////////////////////////////////TEST CASE 3///////////////////////////////////");

        // Set point A to alternating values
        A_X_result = {
            -32'd1000, 32'd900, -32'd800,
            32'd700, -32'd600, 32'd500,
            -32'd400, 32'd300, -32'd200,
            32'd100
        };

        A_Y_result = {
            32'd950, -32'd850, 32'd750,
            -32'd650, 32'd550, -32'd450,
            32'd350, -32'd250, 32'd150,
            -32'd50
        };

        A_Z_result = {
            -32'd100, 32'd90, -32'd80,
            32'd70, -32'd60, 32'd50,
            -32'd40, 32'd30, -32'd20,
            32'd10
        };

        A_T_result = {
            32'd105, -32'd95, 32'd85,
            -32'd75, 32'd65, -32'd55,
            32'd45, -32'd35, 32'd25,
            -32'd15
        };

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 3");
        verify_results("Test Case 3");

        // Test case 4: Uniform values
        $display("\n///////////////////////////////////TEST CASE 4///////////////////////////////////");

        // Set point A to uniform values
        A_X_result = {10{32'd1}};  // All ones
        A_Y_result = {10{32'd2}};  // All twos
        A_Z_result = {10{32'd3}};  // All threes
        A_T_result = {10{32'd4}};  // All fours

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 4");
        verify_results("Test Case 4");

        // Test case 5: Mixed values
        $display("\n///////////////////////////////////TEST CASE 5///////////////////////////////////");

        // Set point A to mixed values
        A_X_result = {
            32'd100, -32'd90, 32'd80,
            -32'd70, 32'd60, -32'd50,
            32'd40, -32'd30, 32'd20,
            -32'd10
        };

        A_Y_result = {
            -32'd95, 32'd85, -32'd75,
            32'd65, -32'd55, 32'd45,
            -32'd35, 32'd25, -32'd15,
            32'd5
        };

        A_Z_result = {
            32'd110, 32'd99, 32'd88,
            32'd77, 32'd66, 32'd55,
            32'd44, 32'd33, 32'd22,
            32'd11
        };

        A_T_result = {
            -32'd110, -32'd99, -32'd88,
            -32'd77, -32'd66, -32'd55,
            -32'd44, -32'd33, -32'd22,
            -32'd11
        };

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 5");
        verify_results("Test Case 5");

        // Test case 6: Zero scalars (a=0, b=0)
        $display("\n///////////////////////////////////TEST CASE 6: ZERO SCALARS///////////////////////////////////");

        // Set both scalars to zero
        a_scalar = 256'h0;
        b_scalar = 256'h0;

        // Use non-zero point coordinates
        A_X_result = {
            32'd100, -32'd90, 32'd80,
            -32'd70, 32'd60, -32'd50,
            32'd40, -32'd30, 32'd20,
            -32'd10
        };

        A_Y_result = {
            -32'd95, 32'd85, -32'd75,
            32'd65, -32'd55, 32'd45,
            -32'd35, 32'd25, -32'd15,
            32'd5
        };

        A_Z_result = {
            32'd110, 32'd99, 32'd88,
            32'd77, 32'd66, 32'd55,
            32'd44, 32'd33, 32'd22,
            32'd11
        };

        A_T_result = {
            -32'd110, -32'd99, -32'd88,
            -32'd77, -32'd66, -32'd55,
            -32'd44, -32'd33, -32'd22,
            -32'd11
        };

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 6: Zero Scalars");
        verify_results("Test Case 6: Zero Scalars");

        // Test case 7: Maximum scalars (a=max, b=max)
        $display("\n///////////////////////////////////TEST CASE 7: LARGE SCALARS///////////////////////////////////");

        // Set both scalars to large values but not maximum
        a_scalar = 256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;
        b_scalar = 256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;

        // Use same point coordinates as previous test
        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 7: Large Scalars");
        verify_results("Test Case 7: Large Scalars");

        // Test case 8: Zero a, Large b
        $display("\n///////////////////////////////////TEST CASE 8: ZERO A, LARGE B///////////////////////////////////");

        // Set a to zero and b to large value but not maximum
        a_scalar = 256'h0;
        b_scalar = 256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 8: Zero A, Large B");
        verify_results("Test Case 8: Zero A, Large B");

        // Test case 9: Large a, Zero b
        $display("\n///////////////////////////////////TEST CASE 9: LARGE A, ZERO B///////////////////////////////////");

        // Set a to large value but not maximum and b to zero
        a_scalar = 256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;
        b_scalar = 256'h0;

        // Start computation and wait for completion
        start = 1;
        @(negedge clk);
        start = 0;

        // Call DPI-C function
        ge_double_scalarmult_dpi(a_scalar, b_scalar, A_X_result, A_Y_result, A_Z_result, A_T_result,
                                dpi_r_X, dpi_r_Y, dpi_r_Z);

        // Wait for RTL computation
        @(posedge done);
        @(negedge clk);

        // Display and verify results
        print_results("Test Case 9: Large A, Zero B");
        verify_results("Test Case 9: Large A, Zero B");

        // Print final test summary
        print_test_summary();

        $finish;
    end

endmodule 