# Enhanced DO file for GE Scalar Multiplication Verification
# Supports coverage collection and advanced verification features

# Clean up old files
quit -sim
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# Clean up old DPI files
foreach file {dpi.dll ge_scalarmult_base.o ge_scalarmult_base_dpi.o} {
    if {[file exists $file]} {
        file delete $file
    }
}

# Set path variables for better organization
set FE_MODULES_PATH "../../fe_modules"
set OTHERS_PATH "../../others"
set GE_MODULES_PATH "../../ge_modules"
set FULL_TEST_PATH "../../../Full/Full_Test"

# Create coverage database directory
if {![file exists coverage]} {
    file mkdir coverage
}

# Compile SystemVerilog files with coverage support
echo "Compiling testbench with coverage support..."
vlog -sv +cover=bcfst -dpiheader dpiheader.h ge_scalarmult_base_dpi_tb_new.sv

# Compile main DUT
echo "Compiling DUT modules..."
vlog -sv +cover=bcfst ge_scaler_mult_base.sv
vlog -sv +cover=bcfst base_rom1.sv

# Compile modules from others directory
echo "Compiling support modules..."
vlog -sv +cover=bcfst $OTHERS_PATH/carry_prop.sv
vlog -sv +cover=bcfst $OTHERS_PATH/decompose.sv
vlog -sv +cover=bcfst $OTHERS_PATH/select.sv
vlog -sv +cover=bcfst $OTHERS_PATH/cmov.sv
vlog -sv +cover=bcfst $OTHERS_PATH/SHL8.sv
vlog -sv +cover=bcfst $OTHERS_PATH/negative.v
vlog -sv +cover=bcfst $OTHERS_PATH/equal.v

# Compile ge modules from ge_modules directory
echo "Compiling GE modules..."
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_madd.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_msub.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_p3_to_p2.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_p3_dbl.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_add.sv
vlog +cover=bcfst $GE_MODULES_PATH/ge_p1p1_to_p3.v
vlog +cover=bcfst $GE_MODULES_PATH/ge_p1p1_to_p2.v
vlog +cover=bcfst $GE_MODULES_PATH/ge_p2_dbl.v

# Compile fe modules from fe_modules directory
echo "Compiling FE modules..."
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_cmov.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_neg.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_tobytes.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_mul_modified.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_add.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_copy.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_sub.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_sq2.sv
vlog -sv +cover=bcfst $FE_MODULES_PATH/fe_sq.sv

# Compile C code for DPI
echo "Compiling DPI C code..."
if {[catch {
    exec gcc -c -I. -I$FULL_TEST_PATH -fPIC $FULL_TEST_PATH/ge_scalarmult_base.c
    exec gcc -c -I. -I$FULL_TEST_PATH -fPIC $FULL_TEST_PATH/ge_scalarmult_base_dpi.c
} result]} {
    echo "Error compiling C code: $result"
    exit 1
}

# Create DPI library
echo "Creating DPI library..."
if {[catch {
    exec gcc -shared -o dpi.dll ge_scalarmult_base.o ge_scalarmult_base_dpi.o
} result]} {
    echo "Error creating DPI library: $result"
    exit 1
}

# Set simulation parameters
set TEST_MODE [expr {[info exists env(TEST_MODE)] ? $env(TEST_MODE) : "full"}]
set NUM_TESTS [expr {[info exists env(NUM_TESTS)] ? $env(NUM_TESTS) : "200"}]
set VERBOSE [expr {[info exists env(VERBOSE)] ? $env(VERBOSE) : "0"}]

# Prepare simulation arguments
set sim_args "-sv_lib dpi work.ge_scalarmult_base_dpi_tb_new"

# Add coverage collection
set sim_args "$sim_args -coverage"

# Add test arguments
set sim_args "$sim_args +NUM_TESTS=$NUM_TESTS"

if {$VERBOSE} {
    set sim_args "$sim_args +VERBOSE"
}

# Run simulation
echo "Starting simulation with the following configuration:"
echo "  Test Mode: $TEST_MODE"
echo "  Number of Tests: $NUM_TESTS"
echo "  Verbose Mode: $VERBOSE"
echo "  Coverage: Enabled"

vsim {*}$sim_args

# Configure wave display
echo "Adding waves..."
add wave -position insertpoint -group "Clock and Control" sim:/ge_scalarmult_base_dpi_tb_new/clk
add wave -position insertpoint -group "Clock and Control" sim:/ge_scalarmult_base_dpi_tb_new/reset
add wave -position insertpoint -group "Clock and Control" sim:/ge_scalarmult_base_dpi_tb_new/start
add wave -position insertpoint -group "Clock and Control" sim:/ge_scalarmult_base_dpi_tb_new/done

add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/a
add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/h_X
add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/h_Y
add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/h_Z
add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/h_T

add wave -position insertpoint -group "Golden Model" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/golden_X
add wave -position insertpoint -group "Golden Model" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/golden_Y
add wave -position insertpoint -group "Golden Model" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/golden_Z
add wave -position insertpoint -group "Golden Model" -radix hex sim:/ge_scalarmult_base_dpi_tb_new/golden_T

add wave -position insertpoint -group "Test Control" sim:/ge_scalarmult_base_dpi_tb_new/current_scalar
add wave -position insertpoint -group "Test Control" sim:/ge_scalarmult_base_dpi_tb_new/execution_cycles
add wave -position insertpoint -group "Test Control" sim:/ge_scalarmult_base_dpi_tb_new/test_count
add wave -position insertpoint -group "Test Control" sim:/ge_scalarmult_base_dpi_tb_new/test_running

# Add DUT internal signals
add wave -position insertpoint -group "DUT Internals" sim:/ge_scalarmult_base_dpi_tb_new/dut/*

# Set run time based on test mode
switch $TEST_MODE {
    "quick" {
        set run_time "1ms"
        echo "Quick test mode - running for $run_time"
    }
    "smoke" {
        set run_time "10ms" 
        echo "Smoke test mode - running for $run_time"
    }
    "regression" {
        set run_time "100ms"
        echo "Regression test mode - running for $run_time"
    }
    default {
        set run_time "-all"
        echo "Full test mode - running until completion"
    }
}

# Configure wave window
configure wave -namecolwidth 250
configure wave -valuecolwidth 250
configure wave -signalnamewidth 1
configure wave -timelineunits ns

# Run the simulation
echo "Running simulation..."
run $run_time

# Generate text coverage reports
echo "Generating coverage reports..."
coverage save coverage/coverage.ucdb

# Create directory for text reports if it doesn't exist
if {![file exists coverage/text_reports]} {
    file mkdir coverage/text_reports
}

# Generate basic coverage reports
vcover report -output coverage/text_reports/summary.txt coverage/coverage.ucdb
vcover report -details -output coverage/text_reports/detailed.txt coverage/coverage.ucdb
vcover report -cvg -output coverage/text_reports/functional.txt coverage/coverage.ucdb

echo "Coverage reports generated in coverage/text_reports/"

# Print simulation summary
echo ""
echo "=========================================="
echo "SIMULATION COMPLETE"
echo "=========================================="
echo "Test Mode: $TEST_MODE"
echo "Number of Tests: $NUM_TESTS"
echo "Coverage reports available in: coverage/text_reports/"
echo "  - summary.txt:    Overall coverage summary"
echo "  - detailed.txt:   Detailed coverage by instance"
echo "  - functional.txt: Functional coverage details"
echo "=========================================="

# Keep simulation open for waveform viewing
echo "Simulation complete. Wave window is open for viewing."