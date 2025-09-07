# Enhanced DO file for GE Double Scalar Multiplication Verification
# Supports coverage collection and advanced verification features

# Clean up old files
quit -sim
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# Clean up old DPI files
foreach file {dpi.dll ge_double_scalarmult_vartime.o ge_double_scalarmult_dpi.o} {
    if {[file exists $file]} {
        file delete $file
    }
}

# Set path variables for better organization
set FE_MODULES_PATH "../../fe_modules"
set OTHERS_PATH "../../others"
set GE_MODULES_PATH "../../ge_modules"
set FULL_TEST_PATH "../../../Full/Full_Test"

# Create coverage database directories
if {![file exists coverage]} {
    file mkdir coverage
}
if {![file exists coverage/code_coverage]} {
    file mkdir coverage/code_coverage
}
if {![file exists coverage/functional_coverage]} {
    file mkdir coverage/functional_coverage
}
if {![file exists coverage/html]} {
    file mkdir coverage/html
}
if {![file exists coverage/html/code]} {
    file mkdir coverage/html/code
}
if {![file exists coverage/html/functional]} {
    file mkdir coverage/html/functional
}
if {![file exists coverage/html/combined]} {
    file mkdir coverage/html/combined
}

# Compile SystemVerilog files with coverage support
echo "Compiling testbench with coverage support..."
vlog -sv +cover=bcfst -dpiheader dpiheader.h ge_double_scalarmult_dpi_tb_new.sv

# Compile main DUT
echo "Compiling DUT modules..."
vlog -sv +cover=bcfst ge_double_scalarmult_new.sv
vlog -sv +cover=bcfst bi-constants-rom.sv

# Compile modules from others directory
echo "Compiling support modules..."
vlog -sv +cover=bcfst $OTHERS_PATH/carry_prop.sv
vlog -sv +cover=bcfst $OTHERS_PATH/decompose.sv
vlog -sv +cover=bcfst $OTHERS_PATH/select.sv
vlog -sv +cover=bcfst $OTHERS_PATH/cmov.sv
vlog -sv +cover=bcfst $OTHERS_PATH/SHL8.sv
vlog -sv +cover=bcfst $OTHERS_PATH/slide_rtl.sv
vlog +cover=bcfst $OTHERS_PATH/negative.v
vlog +cover=bcfst $OTHERS_PATH/equal.v

# Compile ge modules from ge_modules directory
echo "Compiling GE modules..."
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_madd.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_msub.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_p3_to_p2.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_p3_dbl.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_add.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_sub.sv
vlog -sv +cover=bcfst $GE_MODULES_PATH/ge_p3_to_cached.sv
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
    exec gcc -c -I. -I$FULL_TEST_PATH -I"C:/questasim64_2024.1/include" -fPIC "$FULL_TEST_PATH/ge_double_scalarmult_vartime.c"
    exec gcc -c -I. -I$FULL_TEST_PATH -I"C:/questasim64_2024.1/include" -fPIC "$FULL_TEST_PATH/ge_double_scalarmult_dpi.c"
} result]} {
    echo "Error compiling C code: $result"
    exit 1
}

# Create DPI library
echo "Creating DPI library..."
if {[catch {
    exec gcc -shared -o dpi.dll ge_double_scalarmult_vartime.o ge_double_scalarmult_dpi.o
} result]} {
    echo "Error creating DPI library: $result"
    exit 1
}

# Set simulation parameters
set TEST_MODE [expr {[info exists env(TEST_MODE)] ? $env(TEST_MODE) : "full"}]
set NUM_TESTS [expr {[info exists env(NUM_TESTS)] ? $env(NUM_TESTS) : "1000"}]
set VERBOSE [expr {[info exists env(VERBOSE)] ? $env(VERBOSE) : "0"}]

# Prepare simulation arguments
set sim_args "-sv_lib dpi work.ge_double_scalarmult_dpi_tb_new"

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

# Start simulation
vsim {*}$sim_args

# Exclude testbench from coverage
coverage exclude -scope /ge_double_scalarmult_dpi_tb_new

# Wait for simulation to be ready
onbreak {resume}

# Add a small delay to ensure simulation is fully loaded
after 100

# Configure wave display
echo "Adding waves..."

# Check if signals exist before adding them
if {[find signals sim:/ge_double_scalarmult_dpi_tb_new/clk] != ""} {
    add wave -position insertpoint -group "Clock and Control" sim:/ge_double_scalarmult_dpi_tb_new/clk
    add wave -position insertpoint -group "Clock and Control" sim:/ge_double_scalarmult_dpi_tb_new/reset
    add wave -position insertpoint -group "Clock and Control" sim:/ge_double_scalarmult_dpi_tb_new/start
    add wave -position insertpoint -group "Clock and Control" sim:/ge_double_scalarmult_dpi_tb_new/done
} else {
    echo "Warning: Top-level signals not found. Trying alternative paths..."
    # Try alternative signal paths
    catch {
        add wave -position insertpoint -group "Clock and Control" /ge_double_scalarmult_dpi_tb_new/clk
        add wave -position insertpoint -group "Clock and Control" /ge_double_scalarmult_dpi_tb_new/reset
        add wave -position insertpoint -group "Clock and Control" /ge_double_scalarmult_dpi_tb_new/start
        add wave -position insertpoint -group "Clock and Control" /ge_double_scalarmult_dpi_tb_new/done
    }
}

# Add DUT interface signals
catch {
    add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_double_scalarmult_dpi_tb_new/A_in
    add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_double_scalarmult_dpi_tb_new/scalar_a
    add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_double_scalarmult_dpi_tb_new/scalar_b
    add wave -position insertpoint -group "DUT Interface" -radix hex sim:/ge_double_scalarmult_dpi_tb_new/result_rtl
}

# Add DPI results
catch {
    add wave -position insertpoint -group "DPI Results" -radix hex sim:/ge_double_scalarmult_dpi_tb_new/result_dpi
}

# Add test control signals
catch {
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/current_A
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/current_scalar_a
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/current_scalar_b
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/execution_cycles
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/test_count
    add wave -position insertpoint -group "Test Control" sim:/ge_double_scalarmult_dpi_tb_new/test_running
}

# Add DUT internal signals
catch {
    add wave -position insertpoint -group "DUT Internals" sim:/ge_double_scalarmult_dpi_tb_new/dut/*
}

# Alternative: Add all signals from the testbench
catch {
    add wave -position insertpoint -group "All TB Signals" sim:/ge_double_scalarmult_dpi_tb_new/*
}

# Configure wave window
configure wave -namecolwidth 250
configure wave -valuecolwidth 250
configure wave -signalnamewidth 1
configure wave -timelineunits ns

# Update wave display
WaveRestoreZoom {0 ns} {1000 ns}
quietly wave refresh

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

# Run the simulation
echo "Running simulation..."
run -all

# Save coverage data using correct syntax
echo "Saving coverage data..."
coverage save coverage/coverage.ucdb

# Generate code coverage reports - CORRECTED VERSION
echo "\nGenerating code coverage reports..."

# Generate overall summary report
catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/summary.txt -details
}

# Generate specific code coverage reports with correct syntax
catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/branches.txt -code b -details
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/statements.txt -code s -details
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/conditions.txt -code c -details
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/expressions.txt -code e -details
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/toggles.txt -code t -details
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/fsm.txt -code f -details
}

# Generate combined code coverage report
catch {
    vcover report coverage/coverage.ucdb -output coverage/code_coverage/all_code.txt -code bcsetf -details
}

# Generate functional coverage reports - CORRECTED VERSION
echo "\nGenerating functional coverage reports..."

catch {
    vcover report coverage/coverage.ucdb -output coverage/functional_coverage/summary.txt -cvg
}

catch {
    vcover report coverage/coverage.ucdb -output coverage/functional_coverage/details.txt -cvg -details
}

# Generate covergroup specific reports
catch {
    vcover report coverage/coverage.ucdb -output coverage/functional_coverage/covergroups.txt -cvg -details
}

# Generate HTML reports for better viewing
echo "\nGenerating HTML coverage reports..."

# Generate HTML code coverage report
catch {
    vcover report coverage/coverage.ucdb -html -htmldir coverage/html/code -code bcsetf
}

# Generate HTML functional coverage report  
catch {
    vcover report coverage/coverage.ucdb -html -htmldir coverage/html/functional -cvg
}

# Generate HTML combined report
catch {
    vcover report coverage/coverage.ucdb -html -htmldir coverage/html/combined -code bcsetf -cvg
}

# Generate exclusion report if exclusions exist
catch {
    vcover report coverage/coverage.ucdb -output coverage/exclusions.txt -showexcluded
}

# Generate assertion coverage
catch {
    vcover report coverage/coverage.ucdb -output coverage/assertions.txt -assert
}

# Generate directive coverage  
catch {
    vcover report coverage/coverage.ucdb -output coverage/directives.txt -directive
}

# Generate verbose coverage summary
catch {
    vcover report coverage/coverage.ucdb -output coverage/verbose_summary.txt -verbose
}

echo "\nCoverage reports generated in:"
echo "  Code Coverage (Text):    coverage/code_coverage/"
echo "  Functional Coverage:     coverage/functional_coverage/"
echo "  HTML Reports:            coverage/html/"
echo "  Combined Summary:        coverage/code_coverage/summary.txt"
echo "  Exclusions:              coverage/exclusions.txt"
echo "  Assertions:              coverage/assertions.txt"
echo "  Directives:              coverage/directives.txt"

# Print simulation summary
echo "\n=========================================="
echo "SIMULATION COMPLETE"
echo "=========================================="
echo "Test Mode: $TEST_MODE"
echo "Number of Tests: $NUM_TESTS"
echo "Coverage Reports Location:"
echo "  Code Coverage:      coverage/code_coverage/"
echo "  Functional Coverage: coverage/functional_coverage/"
echo "  HTML Reports:       coverage/html/"
echo "=========================================="

# Keep simulation open for waveform viewing
echo "Simulation complete. Wave window is open for viewing."