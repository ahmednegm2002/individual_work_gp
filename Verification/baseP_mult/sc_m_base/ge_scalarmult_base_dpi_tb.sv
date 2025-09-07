`timescale 1ns/1ps

//------------------------------------------------------------------------------
// DPI-C Import - Golden Model Reference
//------------------------------------------------------------------------------
import "DPI-C" function void ge_scalarmult_base_dpi(
    input  bit [255:0] a,     // Input scalar
    output bit [319:0] h_X,   // Output X coordinate
    output bit [319:0] h_Y,   // Output Y coordinate
    output bit [319:0] h_Z,   // Output Z coordinate
    output bit [319:0] h_T    // Output T coordinate
);

module ge_scalarmult_base_dpi_tb;
    //--------------------------------------------------------------------------
    // Clock and Control Signals
    //--------------------------------------------------------------------------
    logic clk;                  // System clock
    logic reset;                // Active-low reset
    logic start;                // Start signal for computation
    logic done;                 // Computation complete signal
    
    //--------------------------------------------------------------------------
    // Test Inputs and DUT Outputs
    //--------------------------------------------------------------------------
    // DUT Input
    logic [255:0] a;            // Scalar input for multiplication
    
    // DUT Outputs (RTL Implementation)
    logic signed [319:0] h_X;   // X coordinate result
    logic signed [319:0] h_Y;   // Y coordinate result
    logic signed [319:0] h_Z;   // Z coordinate result
    logic signed [319:0] h_T;   // T coordinate result
    
    // Golden Model Outputs (DPI-C Reference)
    logic [319:0] golden_X;     // Expected X coordinate
    logic [319:0] golden_Y;     // Expected Y coordinate
    logic [319:0] golden_Z;     // Expected Z coordinate
    logic [319:0] golden_T;     // Expected T coordinate
    
    //--------------------------------------------------------------------------
    // Test Management
    //--------------------------------------------------------------------------
    // Test Vectors
    logic [255:0] test_scalars [0:14];  // Input test cases
    string test_names [0:14];           // Test case names
    
    // Test Statistics
    int test_case;                      // Current test number
    int pass_count;                     // Number of passed tests
    int fail_count;                     // Number of failed tests
    
    // Performance Metrics
    logic [31:0] execution_cycles;      // Cycle counter
    time start_time;                    // Test start timestamp
    time end_time;                      // Test end timestamp
    
    //--------------------------------------------------------------------------
    // DUT Instantiation
    //--------------------------------------------------------------------------
    ge_scalarmult_base dut (
        .clk    (clk),
        .reset  (reset),
        .start  (start),
        .a      (a),
        .h_X    (h_X),
        .h_Y    (h_Y),
        .h_Z    (h_Z),
        .h_T    (h_T),
        .done   (done)
    );
    
    //--------------------------------------------------------------------------
    // Clock Generation - 100MHz (5ns period)
    //--------------------------------------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    //--------------------------------------------------------------------------
    // Performance Monitoring
    //--------------------------------------------------------------------------
    // Cycle counter for performance analysis
    always @(posedge clk or negedge reset) begin
        if (!reset)
            execution_cycles <= 0;
        else if (start)
            execution_cycles <= 0;
        else if (!done)
            execution_cycles <= execution_cycles + 1;
    end
    
    //--------------------------------------------------------------------------
    // Test Execution and Verification
    //--------------------------------------------------------------------------
    // Monitor for test completion and verify results
    always @(posedge done) begin
        end_time = $time;
        
        // Display test completion status
        $display("\nTest Case %0d (%s) Complete:", test_case, test_names[test_case]);
        $display("Execution time: %0d ns (%0d clock cycles)", 
                 end_time - start_time, execution_cycles);
        @(negedge clk);
        
        // Get golden model results for comparison
        ge_scalarmult_base_dpi(a, golden_X, golden_Y, golden_Z, golden_T);
        
        // Display and compare results
        print_results();
        verify_results();
        
        // Proceed to next test or finish
        test_case = test_case + 1;
        if (test_case < 15) begin
            #200 start_test(test_case);
        end else begin
            print_summary();
            #100 $finish;
        end
    end
    
    //--------------------------------------------------------------------------
    // Test Control Tasks
    //--------------------------------------------------------------------------
    // Initialize and start a test case
    task start_test(int tc);
        @(negedge clk);
        reset = 0;
        start = 0;
        #20;
        reset = 1;
        #20;
        a = test_scalars[tc];
        start_time = $time;
        $display("\nStarting Test Case %0d (%s): scalar = %h", tc, test_names[tc], a);
        @(negedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
    endtask
    
    // Print test results
    task print_results();
        $display("RTL Output:");
        $display("X: %h", h_X);
        $display("Y: %h", h_Y);
        $display("Z: %h", h_Z);
        $display("T: %h", h_T);
        
        $display("Golden Model Output:");
        $display("X: %h", golden_X);
        $display("Y: %h", golden_Y);
        $display("Z: %h", golden_Z);
        $display("T: %h", golden_T);
    endtask
    
    // Verify test results
    task verify_results();
        if (h_X == golden_X && h_Y == golden_Y && 
            h_Z == golden_Z && h_T == golden_T) begin
            $display("PASS: RTL matches golden model");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: RTL does not match golden model");
            $display("Differences:");
            if (h_X != golden_X) $display("X mismatch");
            if (h_Y != golden_Y) $display("Y mismatch");
            if (h_Z != golden_Z) $display("Z mismatch");
            if (h_T != golden_T) $display("T mismatch");
            fail_count = fail_count + 1;
        end
        $display("");
    endtask
    
    // Print final test summary
    task print_summary();
        $display("\n========== Test Summary ==========");
        $display("Total tests: %0d", test_case);
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);
        $display("================================\n");
    endtask
    
    //--------------------------------------------------------------------------
    // Test Initialization
    //--------------------------------------------------------------------------
    initial begin
        // Initialize test vectors and names
        test_scalars[0]  = 256'h0d0c0b0af0debc9a78563412000000e5d4c3b2a50000005a4b3c2d1e0f070301; test_names[0]  = "scalar 1";
        test_scalars[1]  = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[1]  = "scalar 2";
        test_scalars[2]  = 256'hefffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff; test_names[2]  = "scalar 3";
        test_scalars[3]  = 256'hef00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00; test_names[3]  = "scalar 4";
        test_scalars[4]  = 256'h1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100; test_names[4]  = "scalar 5";
        test_scalars[5]  = 256'h000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f; test_names[5]  = "scalar 6";
        test_scalars[6]  = 256'h91807f6e5d4c3b2a1908f7e6d5c4b3a2908f7e6d5c4b3a291807f6e5d4c3b2a1; test_names[6]  = "scalar 7";
        test_scalars[7]  = 256'h0000000000000000000000000000000000000000000000000000000000000001; test_names[7]  = "scalar 8";
        test_scalars[8]  = 256'hff00000000000000000000000000000000000000000000000000000000000000; test_names[8]  = "scalar 9";
        test_scalars[9]  = 256'h00000000000000000000000000000000aa000000000000000000000000000000; test_names[9]  = "scalar 10";
        test_scalars[10] = 256'h5555555555555555555555555555555555555555555555555555555555555555; test_names[10] = "scalar 11";
        test_scalars[11] = 256'h0f1e2d3c4b5a69788796a5b4c3d2e1f0efcdab8967452301f0debc9a78563412; test_names[11] = "scalar 12";
        test_scalars[12] = 256'h8000000000000000000000000000000000000000000000000000000000000080; test_names[12] = "scalar 13";
        test_scalars[13] = 256'heffefdfcfbfaf9f8f7f6f5f4f3f2f1f0fffefdfcfbfaf9f8f7f6f5f4f3f2f1f0; test_names[13] = "scalar 14";
        test_scalars[14] = 256'h000102030405060708090a0b0c0d0e0f000102030405060708090a0b0c0d0e0f; test_names[14] = "scalar 15";
        
        // Initialize test control signals
        reset = 0;
        start = 0;
        test_case = 0;
        pass_count = 0;
        fail_count = 0;
        
        // Start the first test after initialization
        #200 start_test(test_case);
    end
    
    //--------------------------------------------------------------------------
    // Timeout Protection
    //--------------------------------------------------------------------------
    initial begin
        #100000000; // 100ms timeout
        $display("TIMEOUT: Test did not complete within 100ms!");
        $display("Current test case: %0d", test_case);
        $display("Simulation terminated due to timeout.");
        $finish;
    end
    
endmodule 