//`timescale 1ns/1ps 

//==============================================================================
// Enhanced Verification Environment for GE Double Scalar Multiplication
// This testbench verifies a hardware implementation of double scalar multiplication
// on an elliptic curve group element (GE) using directed and random testing
// Enhanced with comprehensive functional coverage
//==============================================================================

//------------------------------------------------------------------------------
// DPI-C Import - Golden Model Reference
//------------------------------------------------------------------------------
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

//------------------------------------------------------------------------------
// Test Configuration Class
//------------------------------------------------------------------------------
class test_config;
    static int unsigned num_random_tests = 1000;  // Number of random tests to run
    static int unsigned num_directed_tests = 30; // Increased to accommodate new test cases
    static int unsigned reset_cycles = 5;        // Number of cycles to hold reset
    static int unsigned timeout_cycles = 100000; // Maximum cycles per test
    static bit coverage_enable = 1;             // Enable coverage collection
    static bit debug_enable = 0;                // Enable debug messages
endclass

//------------------------------------------------------------------------------
// Scalar Generator with Constraints
//------------------------------------------------------------------------------
class scalar_gen;
    rand bit [255:0] scalar_a;  // First scalar
    rand bit [255:0] scalar_b;  // Second scalar
    rand bit [3:0] test_type;   // Type of test to generate

    // Test types
    typedef enum {
        TEST_ZERO_BOTH,      // Both scalars zero
        TEST_ZERO_A,         // First scalar zero
        TEST_ZERO_B,         // Second scalar zero
        TEST_ONE_BOTH,       // Both scalars one
        TEST_MAX,            // Maximum allowed values
        TEST_PATTERN,        // Bit patterns
        TEST_SMALL_POS,      // Small positive values
        TEST_SMALL_NEG,      // Small negative values (near ORDER_L)
        TEST_LARGE_POS,      // Large positive values
        TEST_LARGE_NEG,      // Large negative values (near ORDER_L)
        TEST_MIXED_RANGES,   // Mix of different ranges
        TEST_RANDOM          // Fully random (within constraints)
    } test_type_e;

    // Ed25519 constants and ranges
    const bit [255:0] MAX_SCALAR = 255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
    const bit [255:0] ORDER_L    = 255'h1000000000000000000000000000000014DEF9DEA2F79CD65812631A5CF5D3ED;
    
    const bit [255:0] SMALL_POS_MAX = 256'h000000000000000000000000000000000000000000000000000000000000FFFF;
    const bit [255:0] LARGE_POS_MIN = 255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0;
    
    const bit [255:0] SMALL_NEG_MIN = ORDER_L - SMALL_POS_MAX;  // ORDER_L - 65535
    const bit [255:0] SMALL_NEG_MAX = ORDER_L - 1;              // ORDER_L - 1
    const bit [255:0] LARGE_NEG_MIN = ORDER_L - 255'h10000;     // ORDER_L - 65536
    const bit [255:0] LARGE_NEG_MAX = ORDER_L - 1;              // ORDER_L - 1

    constraint test_type_constraint {
        test_type inside {[0:11]};
    }

    constraint msb_constraint {
        scalar_a[255:248] <= 8'h7F;
        scalar_b[255:248] <= 8'h7F;
    }

    constraint scalar_values {
        if (test_type == TEST_ZERO_BOTH) {
            scalar_a == 0;
            scalar_b == 0;
        }
        if (test_type == TEST_ZERO_A) {
            scalar_a == 0;
            scalar_b != 0;
        }
        if (test_type == TEST_ZERO_B) {
            scalar_a != 0;
            scalar_b == 0;
        }
        if (test_type == TEST_ONE_BOTH) {
            scalar_a == 1;
            scalar_b == 1;
        }
        if (test_type == TEST_MAX) {
            scalar_a == MAX_SCALAR;
            scalar_b == MAX_SCALAR;
        }
        if (test_type == TEST_PATTERN) {
            scalar_a == {8'h7F, {31{8'h55}}};
            scalar_b == {8'h7F, {31{8'hAA}}};
        }
        if (test_type == TEST_SMALL_POS) {
            scalar_a inside {[1:SMALL_POS_MAX]};
            scalar_b inside {[1:SMALL_POS_MAX]};
        }
        if (test_type == TEST_SMALL_NEG) {
            scalar_a inside {[SMALL_NEG_MIN:SMALL_NEG_MAX]};
            scalar_b inside {[SMALL_NEG_MIN:SMALL_NEG_MAX]};
        }
        if (test_type == TEST_LARGE_POS) {
            scalar_a inside {[LARGE_POS_MIN:MAX_SCALAR]};
            scalar_b inside {[LARGE_POS_MIN:MAX_SCALAR]};
        }
        if (test_type == TEST_LARGE_NEG) {
            scalar_a inside {[1:SMALL_POS_MAX]};
            scalar_b inside {[LARGE_NEG_MIN:LARGE_NEG_MAX]};
        }
        if (test_type == TEST_MIXED_RANGES) {
            scalar_a inside {
                0,
                1,
                [2:SMALL_POS_MAX],
                [LARGE_POS_MIN:MAX_SCALAR]
            };
            scalar_b inside {
                0,
                1,
                [2:SMALL_POS_MAX],
                [LARGE_POS_MIN:MAX_SCALAR]
            };
        }
    }

    constraint random_dist {
        if (test_type == TEST_RANDOM) {
            scalar_a dist {
                0                   := 5,
                1                   := 5,
                [2:SMALL_POS_MAX]   := 25,
                [LARGE_POS_MIN:MAX_SCALAR] := 25,
                [SMALL_NEG_MIN:SMALL_NEG_MAX] := 20,
                [LARGE_NEG_MIN:LARGE_NEG_MAX] := 20
            };
            scalar_b dist {
                0                   := 5,
                1                   := 5,
                [2:SMALL_POS_MAX]   := 25,
                [LARGE_POS_MIN:MAX_SCALAR] := 25,
                [SMALL_NEG_MIN:SMALL_NEG_MAX] := 20,
                [LARGE_NEG_MIN:LARGE_NEG_MAX] := 20
            };
        }
    }

    function string get_test_name();
        case (test_type)
            TEST_ZERO_BOTH:   return "Zero_Both";
            TEST_ZERO_A:      return "Zero_A";
            TEST_ZERO_B:      return "Zero_B";
            TEST_ONE_BOTH:    return "One_Both";
            TEST_MAX:         return "Max_Values";
            TEST_PATTERN:     return "Pattern";
            TEST_SMALL_POS:   return "Small_Positive";
            TEST_SMALL_NEG:   return "Small_Negative";
            TEST_LARGE_POS:   return "Large_Positive";
            TEST_LARGE_NEG:   return "Large_Negative";
            TEST_MIXED_RANGES: return "Mixed_Ranges";
            TEST_RANDOM:      return "Random";
            default:          return "Unknown";
        endcase
    endfunction

    function void print();
        $display("Test Type: %s", get_test_name());
        $display("Scalar A: %h", scalar_a);
        $display("Scalar B: %h", scalar_b);
    endfunction

    function void check_ranges();
        $display("Range Check:");
        $display("ORDER_L = %h", ORDER_L);
        $display("SMALL_POS_MAX = %h", SMALL_POS_MAX);
        $display("LARGE_POS_MIN = %h", LARGE_POS_MIN);
        $display("SMALL_NEG_MIN = %h (should be < SMALL_NEG_MAX)", SMALL_NEG_MIN);
        $display("SMALL_NEG_MAX = %h", SMALL_NEG_MAX);
        $display("LARGE_NEG_MIN = %h (should be < LARGE_NEG_MAX)", LARGE_NEG_MIN);
        $display("LARGE_NEG_MAX = %h", LARGE_NEG_MAX);
        
        if (SMALL_NEG_MIN > SMALL_NEG_MAX) begin
            $error("Invalid SMALL_NEG range: MIN > MAX");
        end
        if (LARGE_NEG_MIN > LARGE_NEG_MAX) begin
            $error("Invalid LARGE_NEG range: MIN > MAX");
        end
        if (LARGE_POS_MIN > MAX_SCALAR) begin
            $error("Invalid LARGE_POS range: MIN > MAX");
        end
    endfunction
endclass

//------------------------------------------------------------------------------
// Ed25519 Point Generator with Constraints
//------------------------------------------------------------------------------
class point_gen;
    rand bit [319:0] X;  // X coordinate (extended)
    rand bit [319:0] Y;  // Y coordinate (extended)
    rand bit [319:0] Z;  // Z coordinate (extended)
    rand bit [319:0] T;  // T coordinate (extended)
    rand bit [2:0] point_type;   // Type of point to generate

    typedef enum {
        POINT_NEUTRAL,    // Neutral element (identity point)
        POINT_BASE,       // Base point or small multiples
        POINT_RANDOM,     // Random valid point
        POINT_SPECIAL,    // Special pattern points
        POINT_EDGE        // Edge case points
    } point_type_e;

    const bit [255:0] FIELD_SIZE = 255'h7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffed;
    
    const bit [255:0] BASE_X = 256'h216936D3CD6E53FEC0A4E231FDD6DC5C692CC7609525A7B2C9562D608F25D51A;
    const bit [255:0] BASE_Y = 256'h6666666666666666666666666666666666666666666666666666666666666658;
    const bit [255:0] BASE_Z = 256'h0000000000000000000000000000000000000000000000000000000000000001;
    const bit [255:0] BASE_T = BASE_X * BASE_Y;
    
    constraint coord_range {
        X[319:256] == 64'h0;
        Y[319:256] == 64'h0;
        Z[319:256] == 64'h0;
        T[319:256] == 64'h0;
        X[255:0] < FIELD_SIZE;
        Y[255:0] < FIELD_SIZE;
        Z[255:0] < FIELD_SIZE;
        T[255:0] < FIELD_SIZE;
    }

    constraint type_constraint {
        point_type inside {[0:4]};
    }

    constraint point_constraints {
        if (point_type == POINT_NEUTRAL) {
            X == 0;
            Y == 1;
            Z == 1;
            T == 0;
        }
        if (point_type == POINT_BASE) {
            X == {64'h0, BASE_X};
            Y == {64'h0, BASE_Y};
            Z == {64'h0, BASE_Z};
            T == {64'h0, BASE_T};
        }
        if (point_type == POINT_SPECIAL) {
            X inside {{64'h0, 256'h0}, {64'h0, 256'h1}};
            Y inside {{64'h0, 256'h1}};
            Z == {64'h0, 256'h1};
            T == (X * Y);
        }
    }

    constraint random_dist {
        if (point_type == POINT_RANDOM) {
            X[255:0] dist {
                0                   := 5,
                1                   := 5,
                [2:255]             := 45,
                [256:FIELD_SIZE-1]  := 45
            };
            Y[255:0] dist {
                0                   := 5,
                1                   := 5,
                [2:255]             := 45,
                [256:FIELD_SIZE-1]  := 45
            };
            Z[255:0] dist {
                1                   := 30,
                [2:255]             := 35,
                [256:FIELD_SIZE-1]  := 35
            };
        }
    }

    function string get_point_type_name();
        case (point_type)
            POINT_NEUTRAL: return "Neutral";
            POINT_BASE:    return "Base";
            POINT_RANDOM:  return "Random";
            POINT_SPECIAL: return "Special";
            POINT_EDGE:    return "Edge";
            default:       return "Unknown";
        endcase
    endfunction

    function void print();
        $display("Point Type: %s", get_point_type_name());
        $display("X: %h", X);
        $display("Y: %h", Y);
        $display("Z: %h", Z);
        $display("T: %h", T);
    endfunction

    function void post_randomize();
        if (point_type != POINT_NEUTRAL && point_type != POINT_BASE) begin
            T = (X * Y);
        end
    endfunction
endclass

module ge_double_scalarmult_dpi_tb_new;
    logic clk;
    logic reset;
    logic start;
    logic done;
    
    logic [255:0] a_scalar;
    logic [255:0] b_scalar;
    logic [319:0] A_X_result;
    logic [319:0] A_Y_result;
    logic [319:0] A_Z_result;
    logic [319:0] A_T_result;
    
    logic [319:0] r_X;
    logic [319:0] r_Y;
    logic [319:0] r_Z;
    
    logic [319:0] golden_X;
    logic [319:0] golden_Y;
    logic [319:0] golden_Z;
    
    test_config cfg;
    scalar_gen scalar_gen_inst;
    point_gen point_gen_inst;
    int test_count;
    int pass_count;
    int fail_count;
    
    logic [255:0] test_scalars_a [0:29];
    logic [255:0] test_scalars_b [0:29];
    string test_names [0:29];
    
    logic [31:0] execution_cycles;
    time start_time;
    time end_time;
    logic test_running;
    
    typedef struct {
        bit [255:0] scalar_a;
        bit [255:0] scalar_b;
        bit [319:0] point_x;
        bit [319:0] point_y;
        bit [319:0] point_z;
        bit [319:0] point_t;
        bit [31:0] execution_cycles;
        bit is_directed_test;
    } coverage_sample_t;
    
    coverage_sample_t sample_data;
    
    covergroup ge_double_scalarmult_cg @(posedge clk iff (done && test_config::coverage_enable));
        cp_scalar_a: coverpoint sample_data.scalar_a {
            bins zero = {0};
            bins one = {1};
            bins small_pos = {[2:16'hFFFF]};
            bins large_pos = {[49'h1000000000000:255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF]};
            bins pattern_5555 = {256'h5555555555555555555555555555555555555555555555555555555555555555};
            bins pattern_AAAA = {256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA};
            bins max_value = {255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF};
            bins msb_set = {[255'h4000000000000000000000000000000000000000000000000000000000000000:
                             255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF]};
        }
        
        cp_scalar_b: coverpoint sample_data.scalar_b {
            bins zero = {0};
            bins one = {1};
            bins small_pos = {[2:16'hFFFF]};
            bins large_pos = {[49'h1000000000000:255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF]};
            bins pattern_5555 = {256'h5555555555555555555555555555555555555555555555555555555555555555};
            bins pattern_AAAA = {256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA};
            bins max_value = {255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF};
            bins msb_set = {[255'h4000000000000000000000000000000000000000000000000000000000000000:
                             255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF]};
        }
        
        cp_point_x: coverpoint sample_data.point_x {
            bins zero = {0};
            bins one = {1};
            bins small_vals = {[2:255]};
            bins large_vals = {[33'h100000000:64'hFFFFFFFFFFFFFFFF]};
            bins very_large = {[65'h10000000000000000:255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFED]};
            bins base_point_x = {320'h216936D3CD6E53FEC0A4E231FDD6DC5C692CC7609525A7B2C9562D608F25D51A};
        }
        
        cp_point_y: coverpoint sample_data.point_y {
            bins zero = {0};
            bins one = {1};
            bins small_vals = {[2:255]};      
            bins large_vals = {[33'h100000000:64'hFFFFFFFFFFFFFFFF]};
            bins very_large = {[65'h10000000000000000:255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFED]};
            bins base_point_y = {320'h6666666666666666666666666666666666666666666666666666666666666658};
        }
        
        cp_point_z: coverpoint sample_data.point_z {
            bins zero = {0};
            bins one = {1};
            bins small_vals = {[2:255]};
            bins large_vals = {[33'h100000000:64'hFFFFFFFFFFFFFFFF]};
            bins very_large = {[65'h10000000000000000:255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFED]};
        }
        
        cp_test_type: coverpoint sample_data.is_directed_test {
            bins directed = {1};
            bins random = {0};
        }
        
cp_zero_zero: coverpoint (sample_data.scalar_a == 0 && sample_data.scalar_b == 0);
cp_zero_max:  coverpoint (sample_data.scalar_a == 0 && sample_data.scalar_b == 255'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
cp_max_zero:  coverpoint (sample_data.scalar_a == 255'h77FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF && sample_data.scalar_b == 0);
cp_small_small: coverpoint (sample_data.scalar_a inside {[2:16'hFFFF]} && sample_data.scalar_b inside {[2:16'hFFFF]});  



        

        
        cp_scalar_a_msb: coverpoint sample_data.scalar_a[255:248] {
            bins zero_msb = {8'h00};
            bins low_msb = {[8'h01:8'h3F]};
            bins max_msb = {8'h7F};
        }
        
        cp_scalar_b_msb: coverpoint sample_data.scalar_b[255:248] {
            bins zero_msb = {8'h00};
            bins low_msb = {[8'h01:8'h3F]};
            bins max_msb = {8'h7F};
        }
        
        option.per_instance = 1;
        option.comment = "GE Double Scalar Multiplication Coverage";
    endgroup
    
    ge_double_scalarmult_cg cov_group;
    
    task update_coverage();
        sample_data.scalar_a = a_scalar;
        sample_data.scalar_b = b_scalar;
        sample_data.point_x = A_X_result;
        sample_data.point_y = A_Y_result;
        sample_data.point_z = A_Z_result;
        sample_data.point_t = A_T_result;
        sample_data.is_directed_test = (test_count < test_config::num_directed_tests);
        cov_group.sample();
    endtask
    
    ge_double_scalarmult dut (
        .clk    (clk),
        .reset  (reset),
        .start  (start),
        .done   (done),
        .a      (a_scalar),
        .b      (b_scalar),
        .A_X    (A_X_result),
        .A_Y    (A_Y_result),
        .A_Z    (A_Z_result),
        .A_T    (A_T_result),
        .r_X    (r_X),
        .r_Y    (r_Y),
        .r_Z    (r_Z)
    );
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            execution_cycles <= 0;
            test_running <= 0;
        end else if (start && !test_running) begin
            execution_cycles <= 0;
            test_running <= 1;
        end else if (test_running && !done) begin
            execution_cycles <= execution_cycles + 1;
        end else if (done) begin
            test_running <= 0;
        end
    end
    
    always @(posedge done) begin
        end_time = $time;
        
        ge_double_scalarmult_dpi(
            a_scalar, b_scalar,
            A_X_result, A_Y_result, A_Z_result, A_T_result,
            golden_X, golden_Y, golden_Z
        );
        
        update_coverage();
        
        verify_results();
        
        test_count++;
        #200 run_next_test();
    end
    
    task run_next_test();
        if (test_count < test_config::num_directed_tests) begin
            run_directed_test(test_count);
        end else if (test_count < (test_config::num_directed_tests + test_config::num_random_tests)) begin
            run_random_test(test_count - test_config::num_directed_tests);
        end else begin
            print_summary();
            #100 $finish;
        end
    endtask
    
    task run_directed_test(int tc);
        @(negedge clk);
        reset = 0;
        start = 0;
        #20;
        reset = 1;
        #20;
        
        a_scalar = test_scalars_a[tc];
        b_scalar = test_scalars_b[tc];
        
        case (tc)
            15: begin // Neutral point
                point_gen_inst.point_type = point_gen::POINT_NEUTRAL;
                A_X_result = 0;
                A_Y_result = 1;
                A_Z_result = 1;
                A_T_result = 0;
            end
            16: begin // Small point values
                A_X_result = 320'h2;
                A_Y_result = 320'h3;
                A_Z_result = 320'h4;
                A_T_result = A_X_result * A_Y_result;
            end
            17: begin // Large point values
                A_X_result = 320'h0000000100000000;
                A_Y_result = 320'h0000000200000000;
                A_Z_result = 320'h0000000300000000;
                A_T_result = A_X_result * A_Y_result;
            end
            18: begin // Very large point values
                A_X_result = 320'h10000000000000000;
                A_Y_result = 320'h10000000000000001;
                A_Z_result = 320'h10000000000000002;
                A_T_result = A_X_result * A_Y_result;
            end
            25: begin // Point X=1, Y=0, Z=0
                A_X_result = 320'h1;
                A_Y_result = 320'h0;
                A_Z_result = 320'h0;
                A_T_result = 320'h0; // T = X * Y = 1 * 0
            end
            26: begin // Neutral point with scalars (0,0)
                point_gen_inst.point_type = point_gen::POINT_NEUTRAL;
                A_X_result = 320'h0;
                A_Y_result = 320'h1;
                A_Z_result = 320'h1;
                A_T_result = 320'h0;
            end
            27: begin // Base point with scalars (1,1)
                point_gen_inst.point_type = point_gen::POINT_BASE;
                A_X_result = {64'h0, point_gen_inst.BASE_X};
                A_Y_result = {64'h0, point_gen_inst.BASE_Y};
                A_Z_result = {64'h0, point_gen_inst.BASE_Z};
                A_T_result = {64'h0, point_gen_inst.BASE_T};
            end
            default: begin // Default to base point
                point_gen_inst.point_type = point_gen::POINT_BASE;
                A_X_result = {64'h0, point_gen_inst.BASE_X};
                A_Y_result = {64'h0, point_gen_inst.BASE_Y};
                A_Z_result = {64'h0, point_gen_inst.BASE_Z};
                A_T_result = {64'h0, point_gen_inst.BASE_T};
            end
        endcase
        
        start_time = $time;
        
        @(negedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
    endtask
    
    task run_random_test(int tc);
        @(negedge clk);
        reset = 0;
        start = 0;
        #20;
        reset = 1;
        #20;
        
        if (!scalar_gen_inst.randomize()) begin
            $error("Failed to randomize scalars for test %0d", tc);
            fail_count++;
            run_next_test();
            return;
        end
        
        point_gen_inst.point_type = point_gen::POINT_RANDOM;
        if (!point_gen_inst.randomize()) begin
            $error("Failed to generate point for random test %0d", tc);
            fail_count++;
            run_next_test();
            return;
        end
        
        a_scalar = scalar_gen_inst.scalar_a;
        b_scalar = scalar_gen_inst.scalar_b;
        A_X_result = point_gen_inst.X;
        A_Y_result = point_gen_inst.Y;
        A_Z_result = point_gen_inst.Z;
        A_T_result = point_gen_inst.T;
        
        start_time = $time;
        
        @(negedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
    endtask
    
    task print_results();
        $display("\nTest Results:");
        $display("RTL Output:");
        $display("  X = %h", r_X);
        $display("  Y = %h", r_Y);
        $display("  Z = %h", r_Z);
        $display("\nGolden Model Output:");
        $display("  X = %h", golden_X);
        $display("  Y = %h", golden_Y);
        $display("  Z = %h", golden_Z);
        $display("\nTest Inputs:");
        $display("  a = %h", a_scalar);
        $display("  b = %h", b_scalar);
        $display("Input Point:");
        $display("  X = %h", A_X_result);
        $display("  Y = %h", A_Y_result);
        $display("  Z = %h", A_Z_result);
        $display("  T = %h", A_T_result);
        $display("\nExecution time: %0d ns (%0d clock cycles)", 
                 end_time - start_time, execution_cycles);
    endtask
    
    task verify_results();
        if (r_X == golden_X && r_Y == golden_Y && r_Z == golden_Z) begin
            pass_count++;
            if (test_count < test_config::num_directed_tests) begin
                $display("Directed Test: %s", test_names[test_count]);
            end else begin
                $display("Random Test: %0d", test_count - test_config::num_directed_tests);
                $display("Scalar Type: %s", scalar_gen_inst.get_test_name());
                $display("Point Type: %s", point_gen_inst.get_point_type_name());
            end
            print_results();


        end else begin
            $display("\n*** Test %0d FAILED ***", test_count);
            if (test_count < test_config::num_directed_tests) begin
                $display("Directed Test: %s", test_names[test_count]);
            end else begin
                $display("Random Test: %0d", test_count - test_config::num_directed_tests);
                $display("Scalar Type: %s", scalar_gen_inst.get_test_name());
                $display("Point Type: %s", point_gen_inst.get_point_type_name());
            end
            print_results();
            fail_count++;
        end
    endtask
    
    task print_summary();
        $display("\n=== Test Summary ===");
        $display("Total Tests    : %0d", test_count);
        $display("Passed         : %0d", pass_count);
        $display("Failed         : %0d", fail_count);
        if (fail_count > 0) begin
            $display("FAIL RATE      : %0.2f%%", (fail_count * 100.0) / test_count);
        end else begin
            $display("PASS RATE      : 100%%");
        end
        if (test_config::coverage_enable) begin
            $display("Coverage Report:");
            $display("Coverage Percentage: %0.2f%%", cov_group.get_coverage());
        end
        $display("==================\n");
    endtask
    
    initial begin
        cfg = new();
        scalar_gen_inst = new();
        point_gen_inst = new();
        cov_group = new();
        test_count = 0;
        pass_count = 0;
        fail_count = 0;
        
        test_scalars_a[0]  = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[0]  = "Zero Both";
        test_scalars_b[0]  = 256'h0000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[1]  = 256'h0000000000000000000000000000000000000000000000000000000000000001; test_names[1]  = "One Both";
        test_scalars_b[1]  = 256'h0000000000000000000000000000000000000000000000000000000000000001;
        
        test_scalars_a[2]  = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF; test_names[2]  = "Max Both";
        test_scalars_b[2]  = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        
        test_scalars_a[3]  = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[3]  = "Zero A, Large B";
        test_scalars_b[3]  = 256'h7FEFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        
        test_scalars_a[4]  = 256'h7FEFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF; test_names[4]  = "Large A, Zero B";
        test_scalars_b[4]  = 256'h0000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[5]  = 256'h5555555555555555555555555555555555555555555555555555555555555555; test_names[5]  = "Pattern 5555";
        test_scalars_b[5]  = 256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA;
        
        test_scalars_a[6]  = 256'h7FF0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0; test_names[6]  = "Pattern F0F0";
        test_scalars_b[6]  = 256'h0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F0F;
        
        test_scalars_a[7]  = 256'h7FFFFFFFFFFFFFFF0000000000000000000000000000000000000000FFFFFFFF; test_names[7]  = "Mixed Values 1";
        test_scalars_b[7]  = 256'h000000000000FFFFFFFFFFFFFFFFFFFF000000000000FFFFFFFFFFFFFFFFFF00;
        
        test_scalars_a[8]  = 256'h7FFFFFFFFFFFFFFF0000000000000000000000000000000000000000000000FF; test_names[8]  = "Large with Small";
        test_scalars_b[8]  = 256'h0000000000000000000000000000000000000000000000000000000000000001;
        
        test_scalars_a[9]  = 256'h0000000000000000000000000000000000000000000000000000000000000001; test_names[9]  = "Small with Large";
        test_scalars_b[9]  = 256'h7FFFFFFFFFFFFFFF000000000000000000000000000000000000000000000000;
        
        test_scalars_a[10] = 256'h1234567890ABCDEF1234567890ABCDEF1234567890ABCDEF1234567890ABCDEF; test_names[10] = "Complex Pattern 1";
        test_scalars_b[10] = 256'h7EDCBA0987654321FEDCBA0987654321FEDCBA0987654321FEDCBA0987654321;
        
        test_scalars_a[11] = 256'h0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF; test_names[11] = "Complex Pattern 2";
        test_scalars_b[11] = 256'h7EDCBA9876543210FEDCBA9876543210FEDCBA9876543210FEDCBA9876543210;
        
        test_scalars_a[12] = 256'h7F00000000000000000000000000000000000000000000000000000000000000; test_names[12] = "MSB Max Pattern";
        test_scalars_b[12] = 256'h007F000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[13] = 256'h7EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFFFFFFFF; test_names[13] = "Mixed Pattern 1";
        test_scalars_b[13] = 256'h7DFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFFFFFFFF;
        
        test_scalars_a[14] = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF; test_names[14] = "Max with Near Max";
        test_scalars_b[14] = 256'h7EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        
        test_scalars_a[15] = 256'h0000000000000000000000000000000000000000000000000000000000000002; test_names[15] = "Small Both (Neutral Point)";
        test_scalars_b[15] = 256'h0000000000000000000000000000000000000000000000000000000000000003;
        
        test_scalars_a[16] = 256'h000000000000000000000000000000000000000000000000000000000000FFFF; test_names[16] = "Small Both (Small Point)";
        test_scalars_b[16] = 256'h000000000000000000000000000000000000000000000000000000000000FFFE;
        
        test_scalars_a[17] = 256'h000000000000000000000000000000000000000000000000000000000000FFFF; test_names[17] = "Small A, Max B (Large Point)";
        test_scalars_b[17] = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        
        test_scalars_a[18] = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF; test_names[18] = "Max A, Small B (Very Large Point)";
        test_scalars_b[18] = 256'h000000000000000000000000000000000000000000000000000000000000FFFF;
        
        test_scalars_a[19] = 256'h1F00000000000000000000000000000000000000000000000000000000000000; test_names[19] = "Low MSB A, Zero B";
        test_scalars_b[19] = 256'h0000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[20] = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[20] = "Zero A, Low MSB B";
        test_scalars_b[20] = 256'h3F00000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[21] = 256'h1F00000000000000000000000000000000000000000000000000000000000001; test_names[21] = "Low MSB Both";
        test_scalars_b[21] = 256'h2F00000000000000000000000000000000000000000000000000000000000001;
        
        test_scalars_a[22] = 256'h5555555555555555555555555555555555555555555555555555555555555555; test_names[22] = "Pattern 5555 Both";
        test_scalars_b[22] = 256'h5555555555555555555555555555555555555555555555555555555555555555;
        
        test_scalars_a[23] = 256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA; test_names[23] = "Pattern AAAA Both";
        test_scalars_b[23] = 256'h2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA;
        
        test_scalars_a[24] = 256'h1000000000000000000000000000000000000000000000000000000000000000; test_names[24] = "Large Pos Both";
        test_scalars_b[24] = 256'h1000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[25] = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[25] = "Zero Both (X=1,Y=0,Z=0)";
        test_scalars_b[25] = 256'h0000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[26] = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[26] = "Zero Both (Neutral Point)";
        test_scalars_b[26] = 256'h0000000000000000000000000000000000000000000000000000000000000000;
        
        test_scalars_a[27] = 256'h0000000000000000000000000000000000000000000000000000000000000001; test_names[27] = "One Both (Base Point)";
        test_scalars_b[27] = 256'h0000000000000000000000000000000000000000000000000000000000000001;
        
        test_scalars_a[28] = 256'h0000000000000000000000000000000000000000000000000000000000000000; test_names[28] = " zero max";
        test_scalars_b[28] = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;

        test_scalars_a[29] = 256'h7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF; test_names[29] = " max zero";
        test_scalars_b[29] = 256'h0000000000000000000000000000000000000000000000000000000000000000;

        #100 run_next_test();
    end
    
endmodule