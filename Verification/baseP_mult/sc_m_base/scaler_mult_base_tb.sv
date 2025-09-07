`timescale 1ns/1ps
module ge_scalarmult_base_tb;
    // Clock and reset signals
    logic clk;
    logic reset;
    
    // DUT inputs
    logic start;
    logic [255:0] a;  // Scalar input
    
    // DUT outputs
    logic [319:0] h_X, h_Y, h_Z, h_T;  // Output point coordinates
    logic done;
    
    // Expected outputs for test cases
    logic [319:0] expected_X [0:14];
    logic [319:0] expected_Y [0:14];
    logic [319:0] expected_Z [0:14];
    logic [319:0] expected_T [0:14];
    
    // Test vectors
    logic [255:0] test_scalars [0:14];
    string test_names [0:14];
    
    // Test case counter and results tracking
    int test_case;
    int pass_count;
    int fail_count;
    logic [31:0] execution_cycles [0:14];
    time start_time [0:14];
    time end_time [0:14];
    
    // Instantiate the DUT
    ge_scalarmult_base dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .a(a),
        .h_X(h_X),
        .h_Y(h_Y),
        .h_Z(h_Z),
        .h_T(h_T),
        .done(done)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;  // 100MHz clock
    end
    
    // Cycle counter for performance analysis
    logic [31:0] cycle_counter;
    logic counting;
    
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            cycle_counter <= 0;
            counting <= 0;
        end else begin
            if (start) begin
                cycle_counter <= 0;
                counting <= 1;
            end else if (done) begin
                counting <= 0;
                execution_cycles[test_case] <= cycle_counter;
            end else if (counting) begin
                cycle_counter <= cycle_counter + 1;
            end
        end
    end
    
    // Monitor FSM state transitions and intermediate values
    logic [4:0] prev_state;
    /*always @(posedge clk) begin
        if (dut.state != prev_state) begin
            $display("Time %0t: State changed from %s to %s", 
                     $time, state_to_string(prev_state), state_to_string(dut.state));
            prev_state = dut.state;
            
            // Display key intermediate values based on state
            case (dut.state)
                dut.IDLE: begin
                    $display("  - Idle state, waiting for start");
                end
                dut.DECOMPOSE: begin
                    $display("  - Decomposing scalar a: %h", a);
                    
                    $display("===== e_decomp[0:63] values =====");
                        for (int i = 0; i < 64; i++) begin
                        $display("e_decomp[%0d] = (0x%0h)", i, dut.e_decomp[i]);
                        end 
                end
                
                dut.PACK_E: begin
                   $display("  - PACK_E state begins");
                   $display("===== e[0:63] values before packing=====");
                        for (int i = 0; i < 64; i++) begin
                        $display("e[%0d] = (0x%0h)", i, dut.e[i]);
                        end 
                end
                dut.CARRY_PROP: begin
                    $display("  - (after packing) e_packed I/P TO CARRY_PROP IS: %h", dut.e_packed);
                    $display("  - CARRY_PROP state begins");
                    $display("  - Carry propagation result e_prop_result: %h", dut.e_prop_result);
                end
                dut.UNPACK_E: begin
                   $display("  - UNPACK_E state begins");
                end
                dut.INIT_P3_0: begin
                    $display("  - Unpacked e array first1:");
                    for (int j = 0; j < 64; j++) begin
                        if (j % 8 == 0) $display("    e[%0d-%0d]:", j, j+7);
                        $write(" %2h", dut.e[j]);
                        if ((j+1) % 8 == 0) $write("\n");
                    end
                    $display("   - Unpacked e array second1");
                        for (int i = 0; i < 64; i++) begin
                        $display("e[%0d] = (0x%0h)", i, dut.e[i]);
                        end 
                    $display("  - Initializing h (neutral point):");
                end
                dut.INIT_ODD_LOOP: begin
                    $display("    h_X: %h", dut.h_X_reg);
                    $display("    h_Y: %h", dut.h_Y_reg);
                    $display("    h_Z: %h", dut.h_Z_reg);
                    $display("    h_T: %h", dut.h_T_reg);
                end
                dut.SELECT_ODD: begin
                    $display("  - Starting odd loop, i = %0d", dut.i);
                end
                dut.WAIT_SELECT_ODD: begin
                end
                dut.MADD_ODD: begin
                    $display("  - Selecting precomputed point for i = %0d, e[i] = %0h", dut.i, dut.e[dut.i]);
                    $display("    t_yplusx: %h", dut.t_yplusx);
                    $display("    t_yminusx: %h", dut.t_yminusx);
                    $display("    t_xy2d: %h", dut.t_xy2d);
                    $display("  - Performing ge_madd for i = %0d", dut.i);
                    $display("    Input h_X: %h", dut.h_X_reg);
                    $display("    Input h_Y: %h", dut.h_Y_reg);
                    $display("    Input h_Z: %h", dut.h_Z_reg);
                    $display("    Input h_T: %h", dut.h_T_reg);
                    $display("    Output r_X: %h", dut.madd_r_X);
                    $display("    Output r_Y: %h", dut.madd_r_Y);
                    $display("    Output r_Z: %h", dut.madd_r_Z);
                    $display("    Output r_T: %h", dut.madd_r_T);
                end
                dut.TO_P3_ODD: begin
                    $display("  - Converting to p3 for i = %0d", dut.i);
                    $display("    New h_X: %h", dut.p3_X_next);
                    $display("    New h_Y: %h", dut.p3_Y_next);
                    $display("    New h_Z: %h", dut.p3_Z_next);
                    $display("    New h_T: %h", dut.p3_T_next);
                end
                dut.NEXT_ODD: begin
                    $display("    h_X_reg: %h", dut.h_X_reg);
                    $display("    h_Y_reg: %h", dut.h_Y_reg);
                    $display("    h_Z_reg: %h", dut.h_Z_reg);
                    $display("    h_T_reg: %h", dut.h_T_reg);
                end
                dut.INIT_DBL: begin
                    $display("  - Moving to next odd index, i = %0d", dut.i);
                    $display("  - Starting doubling sequence");
                end
                dut.DBL1: begin
                    $display("  - First doubling (p3_dbl):");
                    $display("    Input h_X: %h", dut.h_X_reg);
                    $display("    Input h_Y: %h", dut.h_Y_reg);
                    $display("    Input h_Z: %h", dut.h_Z_reg);
                    $display("    Input h_T: %h", dut.h_T_reg);
                    $display("    Output r_X: %h", dut.p3_dbl_r_X);
                    $display("    Output r_Y: %h", dut.p3_dbl_r_Y);
                    $display("    Output r_Z: %h", dut.p3_dbl_r_Z);
                    $display("    Output r_T: %h", dut.p3_dbl_r_T);
                end
                dut.TO_P2_1: begin
                    $display("  - Converting first double to p2:");
                    $display("    s_X: %h", dut.p2_X_next);
                    $display("    s_Y: %h", dut.p2_Y_next);
                    $display("    s_Z: %h", dut.p2_Z_next);
                end
                dut.DBL2: begin
                    $display("  - Second doubling (p2_dbl):");
                    $display("    Input s_X: %h", dut.s_X);
                    $display("    Input s_Y: %h", dut.s_Y);
                    $display("    Input s_Z: %h", dut.s_Z);
                    $display("    Output r_X: %h", dut.p2_dbl_r_X);
                    $display("    Output r_Y: %h", dut.p2_dbl_r_Y);
                    $display("    Output r_Z: %h", dut.p2_dbl_r_Z);
                    $display("    Output r_T: %h", dut.p2_dbl_r_T);
                end
                dut.TO_P2_2: begin
                    $display("  - Converting second double to p2:");
                    $display("    s_X: %h", dut.p2_X_next);
                    $display("    s_Y: %h", dut.p2_Y_next);
                    $display("    s_Z: %h", dut.p2_Z_next);
                end
                dut.DBL3: begin
                    $display("  - Third doubling (p2_dbl):");
                    $display("    Input s_X: %h", dut.s_X);
                    $display("    Input s_Y: %h", dut.s_Y);
                    $display("    Input s_Z: %h", dut.s_Z);
                    $display("    Output r_X: %h", dut.p2_dbl_r_X);
                    $display("    Output r_Y: %h", dut.p2_dbl_r_Y);
                    $display("    Output r_Z: %h", dut.p2_dbl_r_Z);
                    $display("    Output r_T: %h", dut.p2_dbl_r_T);
                end
                dut.TO_P2_3: begin
                    $display("  - Converting third double to p2:");
                    $display("    s_X: %h", dut.p2_X_next);
                    $display("    s_Y: %h", dut.p2_Y_next);
                    $display("    s_Z: %h", dut.p2_Z_next);
                end
                dut.DBL4: begin
                    $display("  - Fourth doubling (p2_dbl):");
                    $display("    Input s_X: %h", dut.s_X);
                    $display("    Input s_Y: %h", dut.s_Y);
                    $display("    Input s_Z: %h", dut.s_Z);
                    $display("    Output r_X: %h", dut.p2_dbl_r_X);
                    $display("    Output r_Y: %h", dut.p2_dbl_r_Y);
                    $display("    Output r_Z: %h", dut.p2_dbl_r_Z);
                    $display("    Output r_T: %h", dut.p2_dbl_r_T);
                end
                dut.TO_P3_DBL: begin
                    $display("  - Converting final double to p3:");
                    $display("    New h_X: %h", dut.p3_X_next);
                    $display("    New h_Y: %h", dut.p3_Y_next);
                    $display("    New h_Z: %h", dut.p3_Z_next);
                    $display("    New h_T: %h", dut.p3_T_next);
                end
                dut.INIT_EVEN_LOOP: begin
                    $display("    h_X_reg: %h", dut.h_X_reg);
                    $display("    h_Y_reg: %h", dut.h_Y_reg);
                    $display("    h_Z_reg: %h", dut.h_Z_reg);
                    $display("    h_T_reg: %h", dut.h_T_reg);
                end
                dut.SELECT_EVEN: begin
                    $display("  - Starting even loop, i = %0d", dut.i);
                end
                dut.WAIT_SELECT_EVEN: begin
                end               
                dut.MADD_EVEN: begin
                    $display("  - Selecting precomputed point for i = %0d, e[i] = %0h", dut.i, dut.e[dut.i]);
                    $display("    t_yplusx: %h", dut.t_yplusx);
                    $display("    t_yminusx: %h", dut.t_yminusx);
                    $display("    t_xy2d: %h", dut.t_xy2d);
                    $display("  - Performing ge_madd for i = %0d", dut.i);
                    $display("    Input h_X: %h", dut.h_X_reg);
                    $display("    Input h_Y: %h", dut.h_Y_reg);
                    $display("    Input h_Z: %h", dut.h_Z_reg);
                    $display("    Input h_T: %h", dut.h_T_reg);
                    $display("    Output r_X: %h", dut.madd_r_X);
                    $display("    Output r_Y: %h", dut.madd_r_Y);
                    $display("    Output r_Z: %h", dut.madd_r_Z);
                    $display("    Output r_T: %h", dut.madd_r_T);
                end
                dut.TO_P3_EVEN: begin
                    $display("  - Converting to p3 for i = %0d", dut.i);
                    $display("    New h_X: %h", dut.p3_X_next);
                    $display("    New h_Y: %h", dut.p3_Y_next);
                    $display("    New h_Z: %h", dut.p3_Z_next);
                    $display("    New h_T: %h", dut.p3_T_next);
                end
                dut.NEXT_EVEN: begin
                    $display("    h_X_reg: %h", dut.h_X_reg);
                    $display("    h_Y_reg: %h", dut.h_Y_reg);
                    $display("    h_Z_reg: %h", dut.h_Z_reg);
                    $display("    h_T_reg: %h", dut.h_T_reg);
                    @(negedge clk);
                    $display("  - Moving to next even index, i = %0d", dut.i);
                end
                dut.DONE: begin
                    $display("  - Computation complete");
                    $display("    Final h_X: %h", dut.h_X);
                    $display("    Final h_Y: %h", dut.h_Y);
                    $display("    Final h_Z: %h", dut.h_Z);
                    $display("    Final h_T: %h", dut.h_T);
                end
            endcase
        end
    end  */
    
    // Monitor for results
    always @(posedge done) begin
        end_time[test_case] = $time;
        
        $display("Test Case %0d (%s) Complete:", test_case, test_names[test_case]);
        $display("Execution time: %0d ns (%0d clock cycles)", 
                 end_time[test_case] - start_time[test_case],
                 execution_cycles[test_case]);
                 @(negedge clk);
        $display("Resulting point:");
        $display("X: %h", h_X);
        $display("Y: %h", h_Y);
        $display("Z: %h", h_Z);
        $display("T: %h", h_T);
        
        // Compare with expected values
        if (h_X == expected_X[test_case] &&
            h_Y == expected_Y[test_case] &&
            h_Z == expected_Z[test_case] &&
            h_T == expected_T[test_case]) begin
            $display("PASS: Output matches expected value");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: Output does not match expected value");
            $display("Expected:");
            $display("X: %h", expected_X[test_case]);
            $display("Y: %h", expected_Y[test_case]);
            $display("Z: %h", expected_Z[test_case]);
            $display("T: %h", expected_T[test_case]);
            fail_count = fail_count + 1;
        end
        $display("");
        test_case = test_case + 1;
        
        if (test_case < 15) begin
            #20 start_test(test_case);
        end else begin
            $display("========== Test Summary ==========");
            $display("Total tests: %0d", test_case);
            $display("Passed: %0d", pass_count);
            $display("Failed: %0d", fail_count);
            $display("\nPerformance Analysis:");
            for (int i = 0; i < test_case; i++) begin
                $display("Test Case %0d (%s): %0d cycles, %0d ns", 
                         i, test_names[i], execution_cycles[i], 
                         end_time[i] - start_time[i]);
            end
            $display("================================");
            #20 $finish;
        end
    end
    
    // Task to start a test
    task start_test(int tc);
        a = test_scalars[tc];
        start_time[tc] = $time;
        $display("Starting Test Case %0d (%s): scalar = %h", tc, test_names[tc], a);
        start = 1;
        @(posedge clk);
        start = 0;
    endtask
    
    // Main test sequence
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
        
        // Expected outputs
        expected_X[0]  = 320'hffed425dfff0bc4900500a5c00161475ff1c79d9ff52057500b2d7dfff172c96ff9878f800db0efa;
        expected_Y[0]  = 320'h007ed8e0fe6e4ab900723b7a0108895100dc9ad801b66db4ffb81835fe1d58ff0019fecfffbc6bd7;
        expected_Z[0]  = 320'h008dac9e016cada9ff3a881d01503a6300188053fffdac48ff6bc84f013dad47ff8cece1ff493c02;
        expected_T[0]  = 320'h00d3fd2f01ce1892ffb4757dfebcefb1ff202d6bfe0365d500cd41990187370dffd0f83afeec6d85;
        
        expected_X[1]  = 320'h00000000000000000000000000000000000000000000000000000000000000000000000000000000;
        expected_Y[1]  = 320'hffb3a29700d60f45ff02917dff0561f0ff121f86ff7d710e00a357aafff8d73a005d0b2cfff18a93;
        expected_Z[1]  = 320'hffb3a29700d60f45ff02917dff0561f0ff121f86ff7d710e00a357aafff8d73a005d0b2cfff18a93;
        expected_T[1]  = 320'h00000000000000000000000000000000000000000000000000000000000000000000000000000000;
        
        expected_X[2]  = 320'h00645e2cff90ce3e0075c0b90032b997ff961d2b00daf598007ea58cff79d911ffaed901fe7b2010;
        expected_Y[2]  = 320'hffc2e879ffde729d00687464ff37818c00db4c6b00645a72ffb5dfbb00c71295ffe408f0fff46edc;
        expected_Z[2]  = 320'hffb3a29700d60f45ff02917dff0561f0ff121f86ff7d710e00a357aafff8d73a005d0b2cfff18a93;
        expected_T[2]  = 320'h00504b560140a4ffff2b009400289479ff44e423fe48c47aff988470ff94ada700257a67ff95b340;
        
        expected_X[3]  = 320'hff7a914701bec550000869af0064f6c2ff6e2566fefba129ffaa4260fed59d8100c785fd01408961;
        expected_Y[3]  = 320'h006e086ffe95867900bb3969fe0f3340ff76a2d500f32388ffc5b8a1003995f1ff52941afe1e11fc;
        expected_Z[3]  = 320'hff43f4c100e468360042b4fa0086700dff7be8be016926e0004fe6b2ff9c1ae6ffde3f56fe240e22;
        expected_T[3]  = 320'hffbfdca2ff524adc008a2007005ab86400444c3f010894beffea24dbfe8b8812ff9a8555ff07c35b;
        
        expected_X[4]  = 320'h0039b241fee69f6aff22d2f7ffc24d1800e4450efef6c2c8ffaa5be2015acef5ffceb54fffdb6016;
        expected_Y[4]  = 320'h0035e1d9001fd4d8ff11aece01f208d8ff9e174bff5c3ea600bd609cfff3f5c1000fa38b0026aeda;
        expected_Z[4]  = 320'h003f2c60007bcfbbffe6f548ffff64be00ccb785fe529e8affa0febfff3518f1ff5b3cbe018d7508;
        expected_T[4]  = 320'hff0d79e7ff7ecfec00db43ee01964438ff502d14fe4bed7cff3769180195955f0043dd0d00f67123;
        
        expected_X[5]  = 320'hfff11437010a05dcff90d97e00b7c21d00e899860015b032ffc8f6a3ff17a358ff19902bff0e7de0;
        expected_Y[5]  = 320'h006977d9ff0427fb00ef3a98ffb611d5ff304271ff003d0500d98e890119d7e5ff6a369d017c0957;
        expected_Z[5]  = 320'hfffead29fe327b9600fecabefedf7148ff2ed36c006901a7ff92cd3500a3700cff649bb70000ba05;
        expected_T[5]  = 320'h00ca304000aa1b7b00258bac006e03bb00136fcd0098c008ff4446e9fead085b00234fb8fff3cc75;
        
        expected_X[6]  = 320'h00071dd3006c430100617aebffea6859ffb2d4ccff72a748ff969d05004cf4e9ffc4aecf0173b917;
        expected_Y[6]  = 320'h00687765fe82b9f60062d644ff70adc0ff9387b5005f613400158abefe319a40009c6064fffe06c7;
        expected_Z[6]  = 320'h0078d82cfe96861a00750c86ffeb476bff13eb6700a489db00a42f340175fd6efff821e4ff769fb6;
        expected_T[6]  = 320'hff479c930106dd26ffcc58a3ff81209b001b490dfeb64948ff8926e8fe65147a001891ea0165cf8c;
        
        expected_X[7]  = 320'hff9ba1d4006f31c2ff8a3f47ffcd46690069e2d5ff250a68ff815a74008626ef005126ff0184dff0;
        expected_Y[7]  = 320'hffc2e879ffde729d00687464ff37818c00db4c6b00645a72ffb5dfbb00c71295ffe408f0fff46edc;
        expected_Z[7]  = 320'hffb3a29700d60f45ff02917dff0561f0ff121f86ff7d710e00a357aafff8d73a005d0b2cfff18a93;
        expected_T[7]  = 320'hffafb4aafebf5b0100d4ff6cffd76b8700bb1bdd01b73b8600677b90006b5259ffda8599006a4cc0;
        
        expected_X[8]  = 320'hffbe88b2007b6acaff8de23f0145fa3200dcd521017e328eff18cf5101eaab41ffd7a1a1fe5aee0c;
        expected_Y[8]  = 320'hff8b46f900b940ef00d61610ff0948f3007d1066ff18140eff0a4d2afe232b2eff89ded2ffcb3836;
        expected_Z[8]  = 320'hffb3a29700d60f45ff02917dff0561f0ff121f86ff7d710e00a357aafff8d73a005d0b2cfff18a93;
        expected_T[8]  = 320'hff43fbc4febd3470009dda85011fe8c100f53b0900cd925800279a19fe0c41d000e784f5feb7d206;
        
        expected_X[9]  = 320'hff04750901f9075d003185ccfec8c185ff8a341efead5fc2ffc73c9300e4def0ff294bf301ec4b77;
        expected_Y[9]  = 320'hff9e14cbffc78474ff1e80ef006c84c9ff7e6a1501b4c085ff0e3863febf5cbbff1bb76ffeb3d1b6;
        expected_Z[9]  = 320'h007294e8feab3ff4ffc5b77affb7d415ff5145dcfff320b400297d68fefde46b00b8ea7a01204bf4;
        expected_T[9]  = 320'h00fc399efef6d0d6ffefb6edfe000aa200df86a9ff8f30ce00d79049005023f7ffe62c6cfeafcd3a;
        
        expected_X[10] = 320'h00423b12fe74f772ff701f4201485524ff09052fff0cfb73008f7cc900e8f9e1ff1ca2b4fe36a618;
        expected_Y[10] = 320'h00da1798017800b3000abac20002a583ff6d92f7feafd7a3ff24f46a00c2aee100a9466aff06771e;
        expected_Z[10] = 320'h00dfbf0300a1d7a4ffd3a7be0069cdc1ffac72ca01f3705c00cb90d7001b2bae003134c7ff6af8b0;
        expected_T[10] = 320'hff278abefff86e5bffeeba240088e8f1003ed872ffd8150eff08c64d00a781c1ff0ccdc301a33a66;
        
        expected_X[11] = 320'hff27c96afe1a881dff5b5901fe646873ffe48ac6fed14ae200d5e768ff98e0180082f7560149fcbc;
        expected_Y[11] = 320'hff0bc87600194532ff8f4815ff22bcd8ff64e358014d868b002a23bc017a0ac7ff98101d007f52e3;
        expected_Z[11] = 320'h00bfc6b2001471ef0041fa99ffc14711ff4c2c6dffbe3d72ff228563014aec0eff7cacb8fe59e4c2;
        expected_T[11] = 320'h00547585fec4a03c00c7093700463f1cff8ea14afe572f2effd55625ffb758e200742ee9fefaf961;
        
        expected_X[12] = 320'h00099d6c009a1f000042bb40fe1382e80053c12600dc45ffff617313014bf8f100c58b07ff3145e9;
        expected_Y[12] = 320'hff6c26ac011643a0ff7fa06d005c5026007d04ddfe9a2091ff2562f6ff1dcf18fff3672c00eeac65;
        expected_Z[12] = 320'h0094070a01b2076bff79c424fed3bb8dff72d79401aaca8100c2ab35fe957e4d00c1c6a7001c7c1c;
        expected_T[12] = 320'hfff4e97dfe0e17a9ffcd43d701ffab09ff621052fec5c0a3ffa3508900a3c549ffcef758ff6cc91e;
        
        expected_X[13] = 320'h00123f17fe4d4f22ff241cdb0046dd1d00c2ab7e0010a32dffe1e932fe4941a1ff1bb865ffac8209;
        expected_Y[13] = 320'hff09192fffee5d27005d37d9013b5b50ff9d4dc901c752f50035012b00765a29ffe2740501bf0007;
        expected_Z[13] = 320'h008c187dfe5d42e700565e230166fdfe008e672301d1c650ffe0a7c9016577c4001a8bda01721111;
        expected_T[13] = 320'hff3dd32901e480baff7922eeff1f579fff11674200f3daa600483bc801ff224000943801feafa371;
        
        expected_X[14] = 320'h005528e6fee16d6fff37b527ff55145500ee177dfe934b6600d1a75f01e39ba2001166b00030c6ed;
        expected_Y[14] = 320'hffb3027b00dc6491ff16ef3300e330aeff1d17b9006425a8009b8fb0fe1ddc34ff34bf46fee59394;
        expected_Z[14] = 320'hff6f964fff1740f0ff4b24ddff772ccf00d375a4ff2f6ff400595b6a0108625fff2ad0ae015161bb;
        expected_T[14] = 320'h006ee9fb017fc68d00a91f5aff4f0cdbff0b5e82ff4b1666ff63dbdbffbe5d59fff2867c0073dedd;
        
        // Initialize signals
        reset = 0;
        start = 0;
        test_case = 0;
        pass_count = 0;
        fail_count = 0;
        prev_state = dut.IDLE;
        
        #20 reset = 1;
        #20;
        start_test(test_case);
    end
    
    // State to string function
    function string state_to_string(logic [4:0] state);
        case(state)
            5'd0:  return "IDLE";
            5'd1:  return "DECOMPOSE";
            5'd2:  return "PACK_E";
            5'd3:  return "CARRY_PROP";
            5'd4:  return "UNPACK_E";
            5'd5:  return "INIT_P3_0";
            5'd6:  return "INIT_ODD_LOOP";
            5'd7:  return "SELECT_ODD";
            5'd8:  return "MADD_ODD";
            5'd9:  return "TO_P3_ODD";
            5'd10: return "NEXT_ODD";
            5'd11: return "INIT_DBL";
            5'd12: return "DBL1";
            5'd13: return "TO_P2_1";
            5'd14: return "DBL2";
            5'd15: return "TO_P2_2";
            5'd16: return "DBL3";
            5'd17: return "TO_P2_3";
            5'd18: return "DBL4";
            5'd19: return "TO_P3_DBL";
            5'd20: return "INIT_EVEN_LOOP";
            5'd21: return "SELECT_EVEN";
            5'd22: return "MADD_EVEN";
            5'd23: return "TO_P3_EVEN";
            5'd24: return "NEXT_EVEN";
            5'd25: return "DONE";

            default: return $sformatf("UNKNOWN (%0d)", state);
        endcase
    endfunction
    
    // Enhanced timeout mechanism
    initial begin
        #1000000; // 1ms timeout
        $display("TIMEOUT: Test did not complete within 1ms!");
        $display("Last state: %s", state_to_string(dut.state));
        $display("Current i: %0d", dut.i);
        $display("Current h_X: %h", dut.h_X_reg);
        $display("Current e[0]: %h, e[63]: %h", dut.e[0], dut.e[63]);
        $display("Simulation terminated due to timeout.");
        $finish;
    end
    
    // VCD dump for waveform viewing
    /*initial begin
        $dumpfile("ge_scalarmult_base_tb.vcd");
        $dumpvars(0, ge_scalarmult_base_tb);
    end*/
    
endmodule