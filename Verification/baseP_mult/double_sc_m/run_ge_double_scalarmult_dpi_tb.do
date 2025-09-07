# Clean up old files
quit -sim
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# Clean up old DPI files
if {[file exists dpi.dll]} {
    file delete dpi.dll
}
if {[file exists ge_double_scalarmult_vartime.o]} {
    file delete ge_double_scalarmult_vartime.o
}
if {[file exists ge_double_scalarmult_dpi.o]} {
    file delete ge_double_scalarmult_dpi.o
}

# Set path variables for better organization
set FE_MODULES_PATH "../../fe_modules"
set OTHERS_PATH "../../others"
set GE_MODULES_PATH "../../ge_modules"
set FULL_TEST_PATH "../../../Full/Full_Test"

# Update paths to use absolute paths
set CURR_DIR [pwd]
cd ../..
set ROOT_DIR [pwd]
cd $CURR_DIR

set FE_MODULES_PATH "$ROOT_DIR/fe_modules"
set OTHERS_PATH "$ROOT_DIR/others"
set GE_MODULES_PATH "$ROOT_DIR/ge_modules"
set FULL_TEST_PATH "$ROOT_DIR/../Full/Full_Test"

# Compile SystemVerilog files
vlog -sv -dpiheader dpiheader.h ge_double_scalarmult_dpi_tb.sv
vlog -sv ge_double_scalarmult_new.sv
vlog -sv bi-constants-rom.sv

# Compile modules from others directory
vlog -sv $OTHERS_PATH/carry_prop.sv
vlog -sv $OTHERS_PATH/decompose.sv
vlog -sv $OTHERS_PATH/select.sv
vlog -sv $OTHERS_PATH/cmov.sv
vlog -sv $OTHERS_PATH/SHL8.sv
vlog -sv $OTHERS_PATH/slide_rtl.sv
vlog -sv $OTHERS_PATH/negative.v
vlog -sv $OTHERS_PATH/equal.v

# Compile ge modules from ge_modules directory
vlog -sv $GE_MODULES_PATH/ge_madd.sv
vlog -sv $GE_MODULES_PATH/ge_msub.sv
vlog -sv $GE_MODULES_PATH/ge_p3_to_p2.sv
vlog -sv $GE_MODULES_PATH/ge_p3_dbl.sv
vlog -sv $GE_MODULES_PATH/ge_add.sv
vlog -sv $GE_MODULES_PATH/ge_sub.sv
vlog -sv $GE_MODULES_PATH/ge_p3_to_cached.sv
vlog $GE_MODULES_PATH/ge_p1p1_to_p3.v
vlog $GE_MODULES_PATH/ge_p1p1_to_p2.v
vlog $GE_MODULES_PATH/ge_p2_dbl.v

# Compile fe modules from fe_modules directory
vlog -sv $FE_MODULES_PATH/fe_cmov.sv
vlog -sv $FE_MODULES_PATH/fe_neg.sv
vlog -sv $FE_MODULES_PATH/fe_tobytes.sv
vlog -sv $FE_MODULES_PATH/fe_mul_modified.sv
vlog -sv $FE_MODULES_PATH/fe_add.sv
vlog -sv $FE_MODULES_PATH/fe_copy.sv
vlog -sv $FE_MODULES_PATH/fe_sub.sv
vlog -sv $FE_MODULES_PATH/fe_sq2.sv
vlog -sv $FE_MODULES_PATH/fe_sq.sv

# Compile C code for DPI
gcc -c -I. -I"$FULL_TEST_PATH" -I"C:/questasim64_2024.1/include" -fPIC "$FULL_TEST_PATH/ge_double_scalarmult_vartime.c"
gcc -c -I. -I"$FULL_TEST_PATH" -I"C:/questasim64_2024.1/include" -fPIC "$FULL_TEST_PATH/ge_double_scalarmult_dpi.c"
gcc -shared -o dpi.dll ge_double_scalarmult_vartime.o ge_double_scalarmult_dpi.o

# Run simulation
vsim -sv_lib dpi work.ge_double_scalarmult_dpi_tb

# Run the simulation
run -all 