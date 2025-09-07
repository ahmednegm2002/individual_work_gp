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
if {[file exists ge_scalarmult_base.o]} {
    file delete ge_scalarmult_base.o
}
if {[file exists ge_scalarmult_base_dpi.o]} {
    file delete ge_scalarmult_base_dpi.o
}

# Set path variables for better organization
set FE_MODULES_PATH "../../fe_modules"
set OTHERS_PATH "../../others"
set GE_MODULES_PATH "../../ge_modules"

# Compile SystemVerilog files
vlog -sv -dpiheader dpiheader.h ge_scalarmult_base_dpi_tb.sv
vlog -sv ge_scaler_mult_base.sv
vlog -sv base_rom1.sv

# Compile modules from others directory
vlog -sv $OTHERS_PATH/carry_prop.sv
vlog -sv $OTHERS_PATH/decompose.sv
vlog -sv $OTHERS_PATH/select.sv
vlog -sv $OTHERS_PATH/cmov.sv
vlog -sv $OTHERS_PATH/SHL8.sv
vlog -sv $OTHERS_PATH/negative.v
vlog -sv $OTHERS_PATH/equal.v

# Compile ge modules from ge_modules directory
vlog -sv $GE_MODULES_PATH/ge_madd.sv
vlog -sv $GE_MODULES_PATH/ge_msub.sv
vlog -sv $GE_MODULES_PATH/ge_p3_to_p2.sv
vlog -sv $GE_MODULES_PATH/ge_p3_dbl.sv
vlog -sv $GE_MODULES_PATH/ge_add.sv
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
gcc -c -I. -I"../../../Full/Full_Test" -fPIC "../../../Full/Full_Test/ge_scalarmult_base.c"
gcc -c -I. -I"../../../Full/Full_Test" -fPIC "../../../Full/Full_Test/ge_scalarmult_base_dpi.c"

# Create DPI library
gcc -shared -o dpi.dll ge_scalarmult_base.o ge_scalarmult_base_dpi.o

# Run simulation
vsim -sv_lib dpi work.ge_scalarmult_base_dpi_tb

# Add waves if needed
# add wave -position insertpoint sim:/ge_scalarmult_base_dpi_tb/*

# Run the simulation
run -all
quit 