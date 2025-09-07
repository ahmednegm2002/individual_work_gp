`timescale 1ns/1ps
// Specifies the time unit (1ns) and time precision (1ps) for simulation timing.
// This means delays and time measurements are in nanoseconds with picosecond precision.

//==============================================================================
// Enhanced Verification Environment for GE Scalar Multiplication
// Features: Constrained Random, Coverage, Assertions, Scoreboard
// This testbench verifies a hardware implementation of scalar multiplication
// on an elliptic curve group element (GE) using a combination of directed and
// random testing, functional coverage, assertions, and a scoreboard for result
// comparison against a C-based golden model via DPI.
//==============================================================================

//------------------------------------------------------------------------------
// DPI-C Import - Golden Model Reference
// DPI (Direct Programming Interface) allows SystemVerilog to call C functions.
// This imports a C function that serves as the golden reference model for GE
// scalar multiplication, computing expected outputs for verification.
//------------------------------------------------------------------------------
import "DPI-C" function void ge_scalarmult_base_dpi(
    input  bit [255:0] a,     // Input scalar (256-bit)
    output bit [319:0] h_X,   // Output X coordinate (320-bit projective coordinate)
    output bit [319:0] h_Y,   // Output Y coordinate (320-bit projective coordinate)
    output bit [319:0] h_Z,   // Output Z coordinate (320-bit projective coordinate)
    output bit [319:0] h_T    // Output T coordinate (320-bit projective coordinate)
);
// The C function takes a 256-bit scalar and returns the X, Y, Z, T coordinates
// of the resulting point after scalar multiplication on the elliptic curve.

//------------------------------------------------------------------------------
// Test Configuration Class
// This class holds configuration parameters for the testbench, such as the number
// of tests, timeout limits, and weights for different test scenarios.
// It allows customization via command-line arguments.
//------------------------------------------------------------------------------
class test_config;
    // Test control parameters
    int num_random_tests = 5000;   // Changed from 300 to 5000 for more thorough testing
    int timeout_cycles = 10000;   // Maximum cycles to wait for DUT completion
    bit enable_coverage = 1;      // Enable functional coverage collection
    bit verbose_mode = 0;         // Enable verbose output for debugging
    
    // Test weights for different scenarios
    // These weights control the probability of selecting different test types
    // during directed or random test generation.
    int weight_zero = 5;          // Weight for zero scalar test
    int weight_max = 5;           // Weight for maximum scalar test
    int weight_power_of_2 = 10;   // Weight for power-of-2 scalar test
    int weight_random = 70;       // Weight for fully random scalar test
    int weight_corner = 10;       // Weight for corner case scalar test
    
    // Constructor to initialize configuration
    function new();
        // Check for +VERBOSE command-line argument to enable verbose mode
        if ($test$plusargs("VERBOSE")) verbose_mode = 1;
        // Override num_random_tests if specified via +NUM_TESTS=<value>
        if ($value$plusargs("NUM_TESTS=%d", num_random_tests)) 
            $display("Using %0d random tests", num_random_tests);
        // $test$plusargs and $value$plusargs are SystemVerilog functions for
        // parsing command-line arguments during simulation.
    endfunction
endclass

//------------------------------------------------------------------------------
// Scalar Constraint Class for Randomization
// This class defines a random scalar and test type, with constraints to control
// the distribution and values of generated scalars for testing.
// It supports various test scenarios like zero, max, power-of-2, etc.
//------------------------------------------------------------------------------
class scalar_constraint;
    rand bit [255:0] scalar;      // Random 256-bit scalar to be generated
       // Random test type (enum value)
    
    // Define an enumeration for different test types
    typedef enum {
        TEST_ZERO,       // Scalar is 0
        TEST_ONE,        // Scalar is 1
        TEST_MAX,        // Scalar is maximum (all 1s)
        TEST_POWER_OF_2, // Scalar is a power of 2 (single bit set)
        TEST_RANDOM,     // Fully random scalar
        TEST_CORNER_CASE,// Specific corner case values
        TEST_PATTERN     // Specific bit patterns (e.g., alternating 1s/0s)
    } test_type_e;
    
    rand test_type_e test_type;
    // Constraint to control distribution of test types
    constraint test_type_dist {
        // 'dist' specifies the probability weight for each test type
        test_type dist {
            TEST_ZERO       := 5,   // 5% chance for zero
            TEST_ONE        := 5,   // 5% chance for one
            TEST_MAX        := 5,   // 5% chance for max
            TEST_POWER_OF_2 := 15,  // Increased to 15% for better shift coverage
            TEST_RANDOM     := 40,  // Reduced to 40% to give more weight to patterns
            TEST_CORNER_CASE:= 15,  // 15% chance for corner cases
            TEST_PATTERN    := 15   // Increased to 15% for better toggle coverage
        };
    }
    
    // Constraint to define scalar values based on test type
    constraint scalar_value {
        // Tor implementation requirement: most significant byte must be <= 127 (0x7F)
        scalar[255:248] <= 8'h7F;  // Ensures a[31] <= 127 as per C code

        // Each test type constrains the scalar to specific values
        if (test_type == TEST_ZERO) {
            scalar == 256'h0; // Scalar is exactly 0
        }
        else if (test_type == TEST_ONE) {
            scalar == 256'h1; // Scalar is exactly 1
        }
        else if (test_type == TEST_MAX) {
            // Scalar is maximum value (all 1s except MSB which must be 0)
            scalar == 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        }
        else if (test_type == TEST_POWER_OF_2) {
            // Scalar has exactly one bit set (e.g., 2^n)
            $countones(scalar) == 1;
        }
        else if (test_type == TEST_CORNER_CASE) {
            // Enhanced corner cases with MSB byte <= 0x7F constraint
            scalar inside {
                // Maximum allowed value (MSB byte = 0x7F)
                256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF,
                // MSB byte values
                256'h7F00000000000000000000000000000000000000000000000000000000000000,
                256'h4000000000000000000000000000000000000000000000000000000000000000,
                256'h0100000000000000000000000000000000000000000000000000000000000000,
                // Small values
                256'h0000000000000000000000000000000000000000000000000000000000000002,
                // All bits set in lower half
                256'h00000000000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF,
                // All bits set in upper half except MSB byte
                256'h007FFFFF000000000000000000000000000000000000000000000000000000,
                // Alternating bytes with MSB byte <= 0x7F
                256'h7F00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00,
                // Single bit patterns
                256'h0000000000000000000000000000000000000000000000000000000000000080,
                256'h0000000000000000000000000000000000000000000000000000000000008000,
                256'h0000000000000000000000000000000000000000000000000000000000800000,
                // Complex patterns with MSB byte <= 0x7F
                256'h7F00FFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000,
                256'h00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF,
                // High Hamming weight with MSB byte <= 0x7F
                256'h7FFFFFFFFFFFFFFE0000000000000000FFFFFFFFFFFFFFFF0000000000000000,
                // Medium Hamming weight
                256'h00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF
            };
        }
        else if (test_type == TEST_PATTERN) {
            // Enhanced patterns with MSB byte <= 0x7F constraint
            scalar inside {
                // Alternating patterns
                256'h5555555555555555555555555555555555555555555555555555555555555555,
                256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA,
                // Nibble patterns with MSB byte <= 0x7F
                256'h70F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0,
                256'h0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F,
                // Walking ones pattern (8 bits)
                256'h0000000000000000000000000000000000000000000000000000000011111111,
                256'h0000000000000000000000000000000000000000000000001111111100000000,
                // Carry propagation patterns
                256'h0000000000000000000000000000000000000000000000007FFFFFFFFFFFFFFF,
                256'h00000000000000000000000000000000FFFFFFFF00000000FFFFFFFF00000000,
                // Shift operation patterns
                256'h00000000000000000000000000000000000000000000000000000000000000FF,
                256'h000000000000000000000000000000000000000000000000000000000000FF00,
                // Complex patterns with MSB byte <= 0x7F
                256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF,
                256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE,
                // Medium patterns
                256'h00FF00FF00FF00FF00FF00FF00FF00FFFF00FF00FF00FF00FF00FF00FF00FF00,
                256'h70F0F0F0F0F0F0F00F0F0F0F0F0F0F0FF0F0F0F0F0F0F0F00F0F0F0F0F0F0F0F
            };
        }
        // For TEST_RANDOM, no additional constraints (except MSB == 0)
    }
    
    // Function to return a string name for the test type
    function string get_test_name();
        // Case statement maps enum value to human-readable name
        case (test_type)
            TEST_ZERO:       return "Zero";
            TEST_ONE:        return "One";
            TEST_MAX:        return "Max";
            TEST_POWER_OF_2: return "Power_of_2";
            TEST_RANDOM:     return "Random";
            TEST_CORNER_CASE:return "Corner";
            TEST_PATTERN:    return "Pattern";
            default:         return "Unknown";
        endcase
    endfunction
endclass

//------------------------------------------------------------------------------
// Transaction Class
// This class represents a single test transaction, storing input scalar,
// expected and actual outputs, timing information, and comparison results.
// It includes methods to compare results and print transaction details.
//------------------------------------------------------------------------------
class transaction;
    bit [255:0] scalar;              // Input scalar for this test
    bit [319:0] expected_X, expected_Y, expected_Z, expected_T; // Expected outputs from golden model
    bit [319:0] actual_X, actual_Y, actual_Z, actual_T;         // Actual outputs from DUT
    time start_time, end_time;       // Start and end time of test execution
    int cycles;                      // Number of clock cycles taken
    string test_name;                // Name of the test (e.g., "Zero", "Random_1")
    bit result_valid;                // Flag indicating if results are valid
    
    // Function to compare actual vs. expected outputs
    function bit compare();
        // Returns 1 if all coordinates match, 0 otherwise
        return (actual_X == expected_X && 
                actual_Y == expected_Y && 
                actual_Z == expected_Z && 
                actual_T == expected_T);
    endfunction
    
    // Function to print transaction details
    function void print();
        // Display test name, scalar, execution time, and comparison result
        $display("Transaction: %s", test_name);
        $display("  Scalar: %h", scalar);
        $display("  Cycles: %0d, Execution Time: %0t", cycles, end_time - start_time);
        $display("  Match: %s", compare() ? "PASS" : "FAIL");
        // If comparison fails, show expected vs. actual values
      if (! compare) begin
                    $display("  Expected X: %h, Got: %h", expected_X, actual_X);
            $display("  Expected Y: %h, Got: %h", expected_Y, actual_Y);
            $display("  Expected Z: %h, Got: %h", expected_Z, actual_Z);
            $display("  Expected T: %h, Got: %h", expected_T, actual_T);        
      end

        
    endfunction
endclass

//------------------------------------------------------------------------------
// Scoreboard Class
// This class maintains a queue of transactions, tracks pass/fail counts,
// and computes summary statistics like average cycles and pass rate.
// It prints a final verification summary.
//------------------------------------------------------------------------------
class scoreboard;
    transaction queue[$];   // Queue to store all transactions
    int pass_count = 0;     // Number of passing tests
    int fail_count = 0;     // Number of failing tests
    int total_cycles = 0;   // Total clock cycles across all tests
    time total_time = 0;    // Total execution time across all tests
    
    // Function to add a transaction to the scoreboard
    function void add_transaction(transaction tr);
        queue.push_back(tr); // Add transaction to queue
        if (tr.compare()) begin
            pass_count++;   // Increment pass count if comparison succeeds
        end else begin
            fail_count++;   // Increment fail count if comparison fails
            tr.print();     // Print details of failed transaction
        end
        total_cycles += tr.cycles; // Accumulate cycles
        total_time += (tr.end_time - tr.start_time); // Accumulate time
    endfunction
    
    // Function to print verification summary
    function void print_summary();
        // Calculate average cycles and time per test
        real avg_cycles = (queue.size() > 0) ? real'(total_cycles) / real'(queue.size()) : 0;
        real avg_time_ns = (queue.size() > 0) ? real'(total_time) / real'(queue.size()) : 0;
        
        // Display formatted summary
        $display("\n" + {"="*60});
        $display("VERIFICATION SUMMARY");
        $display({"="*60});
        $display("Total Tests:     %0d", queue.size());
        $display("Passed:          %0d", pass_count);
        $display("Failed:          %0d", fail_count);
        $display("Pass Rate:       %.2f%%", pass_count * 100.0 / queue.size());
        $display("Avg Cycles:      %.1f", avg_cycles);
        $display("Avg Time:        %.1f ns", avg_time_ns);
        $display({"="*60});
        
        // Indicate overall verification status
        if (fail_count > 0) begin
            $display("VERIFICATION FAILED!");
            $error("Found %0d mismatches", fail_count);
        end else begin
            $display("VERIFICATION PASSED!");
        end
    endfunction
endclass

//------------------------------------------------------------------------------
// Main Testbench Module
// This module is the top-level testbench, instantiating the DUT (Device Under Test),
// verification environment, and controlling the test execution flow.
// It includes clock generation, assertions, and test tasks.
//------------------------------------------------------------------------------
module ge_scalarmult_base_dpi_tb_new;
    
    //--------------------------------------------------------------------------
    // Clock and Control Signals
    // Signals to interface with the DUT and control test execution
    //--------------------------------------------------------------------------
    logic clk;    // Clock signal for DUT and testbench
    logic reset;  // Active-low reset signal
    logic start;  // Start signal to initiate DUT computation
    logic done;   // Done signal from DUT indicating computation completion
    
    //--------------------------------------------------------------------------
    // DUT Interface
    // Signals connecting to the DUT's input (scalar) and outputs (coordinates)
    //--------------------------------------------------------------------------
    logic [255:0] a;                    // Input scalar to DUT
    logic signed [319:0] h_X, h_Y, h_Z, h_T; // Output coordinates from DUT
    
    //--------------------------------------------------------------------------
    // Golden Model Outputs
    // Outputs from the DPI-C golden model for comparison
    //--------------------------------------------------------------------------
    logic [319:0] golden_X, golden_Y, golden_Z, golden_T;
    
    //--------------------------------------------------------------------------
    // Test Control Variables
    // Variables to track test progress and performance
    //--------------------------------------------------------------------------
    logic [255:0] current_scalar; // Current scalar being tested
    logic [31:0] execution_cycles; // Number of cycles for current test
    int test_count = 0;           // Total number of tests run
    time start_time, end_time;    // Timing for test execution
    bit test_running = 0;         // Flag indicating test in progress
    
    //--------------------------------------------------------------------------
    // Coverage Groups
    // This covergroup defines functional coverage points to measure how thoroughly
    // the input scalar and performance metrics have been tested.
    // It includes bins for scalar values, bit patterns, MSBs, LSBs, and execution time.
    //--------------------------------------------------------------------------
    covergroup scalar_coverage;
        // Coverage point for scalar values
        scalar_cp: coverpoint current_scalar {
            bins zero = {256'h0}; // Scalar is 0
            bins one = {256'h1};  // Scalar is 1
            bins max_val = {256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF}; // Max value
            bins small_vals = {[256'h2:256'hFF]}; // Small values (2 to 255)
            bins medium_vals = {[256'h100:256'hFFFF]}; // Medium values (256 to 65535)
            bins large_vals = {[256'h10000:256'hFFFFFFFF]}; // Large values
            bins very_large_vals = {[256'h100000000:$]}; // Very large values
        }
        
        // Coverage point for specific bit patterns
        bit_pattern_cp: coverpoint current_scalar {
            bins all_ones = {256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF}; // All 1s except MSB byte <= 0x7F
            bins all_zeros = {256'h0}; // All 0s
            bins alternating_01 = {256'h5555555555555555555555555555555555555555555555555555555555555555}; // 01 pattern
            bins nibble_pattern = {256'h70F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0}; // F0F0 pattern (MSB byte <= 0x7F)
        }
        
        // Coverage point for most significant byte
        msb_cp: coverpoint current_scalar[255:248] {
            bins zero_msb = {8'h00}; // MSB byte is 0
            bins non_zero_msb = {[8'h01:8'hFF]}; // Non-zero MSB
            bins high_msb = {[8'h80:8'hFF]}; // High MSB values
        }
        
        // Coverage point for least significant byte
        lsb_cp: coverpoint current_scalar[7:0] {
            bins zero_lsb = {8'h00}; // LSB byte is 0
            bins odd_lsb = {8'h01, 8'h03, 8'h05, 8'h07, 8'h09, 8'h0B, 8'h0D, 8'h0F}; // Odd LSBs
            bins even_lsb = {8'h02, 8'h04, 8'h06, 8'h08, 8'h0A, 8'h0C, 8'h0E}; // Even LSBs
            bins high_lsb = {[8'h80:8'hFF]}; // High LSB values
        }
        

        

    endgroup

    //--------------------------------------------------------------------------
    // Verification Environment
    // Instances of verification classes for configuration, stimulus, and checking
    //--------------------------------------------------------------------------
    test_config cfg;          // Test configuration object
    scalar_constraint scalar_gen; // Scalar constraint object for randomization
    scoreboard sb;            // Scoreboard for tracking results
    scalar_coverage cov;      // Coverage object for functional coverage
    
    //--------------------------------------------------------------------------
    // DUT Instantiation
    // Connects the DUT (ge_scalarmult_base) to the testbench signals
    //--------------------------------------------------------------------------
    ge_scalarmult_base dut (
        .clk    (clk),    // Clock input
        .reset  (reset),  // Reset input
        .start  (start),  // Start input
        .a      (a),      // Scalar input
        .h_X    (h_X),    // X coordinate output
        .h_Y    (h_Y),    // Y coordinate output
        .h_Z    (h_Z),    // Z coordinate output
        .h_T    (h_T),    // T coordinate output
        .done   (done)    // Done output
    );
    
    //--------------------------------------------------------------------------
    // Clock Generation - 100MHz
    // Generates a 100MHz clock (10ns period, 5ns high/low)
    //--------------------------------------------------------------------------
    initial begin
        clk = 0; // Initialize clock to 0
        forever #5 clk = ~clk; // Toggle every 5ns (100MHz)
    end
    
    //--------------------------------------------------------------------------
    // Performance Counter
    // Counts clock cycles during test execution to measure performance
    //--------------------------------------------------------------------------
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            execution_cycles <= 0; // Reset cycle counter
        end else if (start && !test_running) begin
            execution_cycles <= 0; // Start new test
            test_running <= 1;    // Mark test as running
        end else if (test_running && !done) begin
            execution_cycles <= execution_cycles + 1; // Increment cycle count
        end else if (done) begin
            test_running <= 0; // Test complete
        end
    end
    
    //--------------------------------------------------------------------------
    // Test Execution Process
    // Main initial block to set up and run the verification environment
    //--------------------------------------------------------------------------
    initial begin
        // Initialize verification environment objects
        cfg = new();          // Create test configuration
        scalar_gen = new();   // Create scalar constraint generator
        sb = new();           // Create scoreboard
        cov = new();          // Create coverage group
        
        // Display test configuration
        $display("Starting Enhanced GE Scalar Multiplication Verification");
        $display("Configuration:");
        $display("  Random Tests: %0d", cfg.num_random_tests);
        $display("  Timeout: %0d cycles", cfg.timeout_cycles);
        $display("  Coverage: %s", cfg.enable_coverage ? "ON" : "OFF");

        
        // Reset the DUT
        reset_dut();
        
        // Run directed tests (predefined scalars)
        run_directed_tests();
        
        // Run random tests (constrained random scalars)
        run_random_tests();
        
        // Print final verification summary
        sb.print_summary();
        
        // Display coverage results if enabled
        if (cfg.enable_coverage) begin
            $display("\nCoverage Summary:");
            $display("Scalar Coverage: %.2f%%", cov.get_coverage());
        end
        
        // End simulation
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // Test Tasks
    // Tasks to perform specific test operations like reset and test execution
    //--------------------------------------------------------------------------
    
    // Task to reset the DUT
    task reset_dut();
        reset = 0; // Assert reset (active-low)
        start = 0; // Clear start signal
        a = 0;     // Clear input scalar
        repeat(10) @(posedge clk); // Wait 10 cycles
        reset = 1; // Deassert reset
        repeat(5) @(posedge clk);  // Wait 5 more cycles
        $display("DUT Reset Complete");
    endtask
    
    // Task to run directed tests with predefined scalars
    task run_directed_tests();
        // Array of predefined scalars for directed testing
        static logic [255:0] directed_scalars[16] = '{
            256'h0000000000000000000000000000000000000000000000000000000000000000, // Zero
            256'h0000000000000000000000000000000000000000000000000000000000000001, // One
            256'h0000000000000000000000000000000000000000000000000000000000000002, // Two
            256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF, // Max
            256'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE, // Max-1
            256'h8000000000000000000000000000000000000000000000000000000000000000, // MSB set
            256'h0000000000000000000000000000000000000000000000000000000000000080, // LSB high
            256'h5555555555555555555555555555555555555555555555555555555555555555, // Alternating
            256'hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA, // Alternating
            256'hF0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0, // Nibble pattern
            256'h0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F, // Nibble pattern
            256'h1000000000000000000000000000000000000000000000000000000000000000, // Power of 2
            256'h0010000000000000000000000000000000000000000000000000000000000000, // Power of 2
            256'h0000000000100000000000000000000000000000000000000000000000000000, // Power of 2
            256'h0000000000000000000100000000000000000000000000000000000000000000, // Power of 2
            256'h0000000000000010000000000000000000000000000000000000000000000000  // Power of 2
        };
        
        // Array of test names corresponding to the scalars
        static string test_names[16] = '{
            "Zero", "One", "Two", "Max", "Max-1", "MSB_Set", "LSB_High",
            "Alt_01", "Alt_10", "Nibble_F0", "Nibble_0F", "Pow2_252", 
            "Pow2_244", "Pow2_212", "Pow2_180", "Pow2_148"
        };
        
        $display("\n=== Running Directed Tests ===");
        
        // Run each directed test
        for (int i = 0; i < 16; i++) begin
            run_single_test(directed_scalars[i], test_names[i]);
        end
        
        $display("Directed tests complete: %0d tests", 16);
    endtask
    
    // Task to run random tests using constrained randomization
    task run_random_tests();
        $display("\n=== Running Random Tests ===");
        
        // Run specified number of random tests
        for (int i = 0; i < cfg.num_random_tests; i++) begin
            if (scalar_gen.randomize()) begin
                // If randomization succeeds, run test with generated scalar
                run_single_test(scalar_gen.scalar, 
                               $sformatf("%s_%0d", scalar_gen.get_test_name(), i));
            end else begin
                // If randomization fails, report error
                $error("Failed to randomize scalar for test %0d", i);
            end
        end
        
        $display("Random tests complete: %0d tests", cfg.num_random_tests);
    endtask
    
    // Task to run a single test with a given scalar and test name
    task run_single_test(logic [255:0] test_scalar, string test_name);
        automatic transaction tr = new(); // Create new transaction object
        
        // Setup transaction
        tr.scalar = test_scalar; // Set input scalar
        tr.test_name = test_name; // Set test name
        current_scalar = test_scalar; // Update global scalar for coverage
        
        // Sample coverage if enabled
        if (cfg.enable_coverage) cov.sample();
        
        // Apply stimulus to DUT
        @(negedge clk); // Synchronize to negedge for setup
        a = test_scalar; // Apply scalar input
        tr.start_time = $time; // Record start time
        start = 1; // Assert start signal
        @(posedge clk); // Wait for posedge
        start = 0; // Deassert start signal
        
        // Wait for DUT to complete
        wait(done); // Block until done is asserted
        @(posedge clk); // Wait one more cycle
        tr.end_time = $time; // Record end time
        tr.cycles = execution_cycles; // Record cycle count
        
        // Capture DUT outputs
        tr.actual_X = h_X;
        tr.actual_Y = h_Y;
        tr.actual_Z = h_Z;
        tr.actual_T = h_T;
        
        // Get expected results from golden model
        ge_scalarmult_base_dpi(test_scalar, tr.expected_X, tr.expected_Y, 
                              tr.expected_Z, tr.expected_T);
        
        // Update golden model signals for waveform viewing
        golden_X = tr.expected_X;
        golden_Y = tr.expected_Y;
        golden_Z = tr.expected_Z;
        golden_T = tr.expected_T;
        
        // Add transaction to scoreboard
        sb.add_transaction(tr);
        
        test_count++; // Increment test counter
        
        // Print transaction details if verbose or if test fails
        if (cfg.verbose_mode || !tr.compare()) begin
            tr.print();
        end
        
        // Small delay between tests to avoid overlap
        repeat(5) @(posedge clk);
    endtask
    
    //--------------------------------------------------------------------------
    // Timeout Monitor
    // Global timeout to prevent simulation from hanging
    //--------------------------------------------------------------------------
    initial begin
        #50ms; // Wait 50 milliseconds
        $error("Global timeout reached!");
        sb.print_summary(); // Print summary before exiting
        $finish; // Terminate simulation
    end
    
endmodule