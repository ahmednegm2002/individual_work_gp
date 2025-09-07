module ge_scalarmult_base(
    input logic clk,
    input logic reset,
    input logic start,          // Start signal to begin computation
    input logic [255:0] a,      // 256-bit scalar input (a), equivalent to unsigned char a[32]
    output logic signed [319:0] h_X,   // Output X coordinate p3
    output logic signed [319:0] h_Y,   // Output Y coordinate p3
    output logic signed [319:0] h_Z,   // Output Z coordinate p3
    output logic signed [319:0] h_T,   // Output T coordinate p3
    output logic done           // Done signal to indicate completion
);
    // Internal signal declarations
    logic signed [7:0] e [0:63];         // Exponent array, 64 elements, each 8-bits  
    logic signed [511:0] e_packed;       // Packed version of e for the carry_prop module
    logic signed [511:0] e_prop_result;  // Result from carry_prop
    logic signed [7:0] e_decomp [0:63];  // Output from decompose module
    
    // Intermediate results for each module
    logic signed [319:0] madd_r_X, madd_r_Y, madd_r_Z, madd_r_T;       // Outputs from ge_madd
    logic signed [319:0] p3_dbl_r_X, p3_dbl_r_Y, p3_dbl_r_Z, p3_dbl_r_T; // Outputs from ge_p3_dbl
    logic signed [319:0] p2_dbl_r_X, p2_dbl_r_Y, p2_dbl_r_Z, p2_dbl_r_T; // Outputs from ge_p2_dbl
    
    // Selected r values based on the active module
    logic signed [319:0] r_X, r_Y, r_Z, r_T;
    
    // Temporary p2 point
    logic signed [319:0] s_X, s_Y, s_Z, s_T;    // Temporary p2 point
    
    // Precomputed point
    logic signed [319:0] t_yplusx, t_yminusx, t_xy2d;
    
    
    // Output registers
    logic signed [319:0] h_X_reg, h_Y_reg, h_Z_reg, h_T_reg;
    
    // Counter and control
    logic [6:0] i;  // Loop counter
    logic done_reg;

    // Module control signals
    logic select_en;          // Enable signal for select module
    logic ge_madd_en;         // Enable signal for ge_madd module
    logic p1p1_to_p3_en;      // Enable signal for p1p1_to_p3 module
    logic p3_dbl_en;          // Enable signal for ge_p3_dbl module
    logic p1p1_to_p2_en;      // Enable signal for p1p1_to_p2 module
    logic p2_dbl_en;          // Enable signal for ge_p2_dbl module

    // Module output registers
    logic signed [319:0] p3_X_next, p3_Y_next, p3_Z_next, p3_T_next;  // Next p3 point values
    logic signed [319:0] p2_X_next, p2_Y_next, p2_Z_next ;  // Next p2 point values

    // FSM state declarations
    typedef enum logic [4:0] {
        IDLE,               // Waiting for start
        DECOMPOSE,          // Decompose scalar a into e
        PACK_E,             // Pack e array into e_packed for carry_prop
        CARRY_PROP,         // Carry propagation
        UNPACK_E,           // Unpack e_prop_result into e array
        INIT_P3_0,          // Initialize h to neutral point
        INIT_ODD_LOOP,      // Initialize odd indices loop
        SELECT_ODD,         // Select for odd index
        MADD_ODD,           // ge_madd for odd index
        TO_P3_ODD,          // Convert to p3 after odd operation
        NEXT_ODD,           // Move to next odd index
        INIT_DBL,           // Initialize doubling sequence
        DBL1,               // First doubling
        TO_P2_1,            // Convert to p2 after first doubling
        DBL2,               // Second doubling
        TO_P2_2,            // Convert to p2 after second doubling
        DBL3,               // Third doubling
        TO_P2_3,            // Convert to p2 after third doubling
        DBL4,               // Fourth doubling
        TO_P3_DBL,          // Convert to p3 after fourth doubling
        INIT_EVEN_LOOP,     // Initialize even indices loop
        SELECT_EVEN,        // Select for even index
        MADD_EVEN,          // ge_madd for even index
        TO_P3_EVEN,         // Convert to p3 after even operation
        NEXT_EVEN,          // Move to next even index
        DONE                // Operation complete
    } state_t;
    
    state_t state, next_state;

    

    // Instantiate submodules
    decompose decomp_inst (
        .a(a),
        .e(e_decomp)
    );

    carry_prop carry_inst (
        .e_in(e_packed),
        .e_out(e_prop_result)
    );

    wire [4:0] pos;
    assign pos = i / 2 ;


    
    select select_inst (
        .pos(pos),
        .b(e[i]),
        .t_yplusx(t_yplusx),
        .t_yminusx(t_yminusx),
        .t_xy2d(t_xy2d)
    );
    
    // Updated ge_madd instantiation
    ge_madd ge_madd_inst (
        .p_X(h_X_reg), .p_Y(h_Y_reg), .p_Z(h_Z_reg), .p_T(h_T_reg),
        .q_yplusx(t_yplusx), .q_yminusx(t_yminusx), .q_xy2d(t_xy2d),
        .r_X(madd_r_X), .r_Y(madd_r_Y), .r_Z(madd_r_Z), .r_T(madd_r_T)
    );

    ge_p1p1_to_p3 ge_p1p1_to_p3_inst (
        .p_X(r_X), .p_Y(r_Y), .p_Z(r_Z), .p_T(r_T),
        .r_X(p3_X_next), .r_Y(p3_Y_next), .r_Z(p3_Z_next), .r_T(p3_T_next)
    );
    
    ge_p3_dbl ge_p3_dbl_inst (
        .p_X(h_X_reg), .p_Y(h_Y_reg), .p_Z(h_Z_reg), .p_T(h_T_reg),
        .r_X(p3_dbl_r_X), .r_Y(p3_dbl_r_Y), .r_Z(p3_dbl_r_Z), .r_T(p3_dbl_r_T)
    );
    
    ge_p1p1_to_p2 ge_p1p1_to_p2_inst (
        .r_X(p2_X_next), .r_Y(p2_Y_next), .r_Z(p2_Z_next),
        .p_X(r_X), .p_Y(r_Y), .p_Z(r_Z), .p_T(r_T)
    );
    
    ge_p2_dbl ge_p2_dbl_inst (
        .p_X(s_X), .p_Y(s_Y), .p_Z(s_Z),
        .r_X(p2_dbl_r_X), .r_Y(p2_dbl_r_Y), .r_Z(p2_dbl_r_Z), .r_T(p2_dbl_r_T)
    );


    // Mux sequential logic to select r_X, r_Y, r_Z, r_T
always_ff @(posedge clk or negedge reset) begin
    if (!reset) begin
        r_X <= '0;
        r_Y <= '0;
        r_Z <= '0;
        r_T <= '0;
    end else begin
        if (ge_madd_en) begin
            r_X <= madd_r_X;
            r_Y <= madd_r_Y;
            r_Z <= madd_r_Z;
            r_T <= madd_r_T;
        end else if (p3_dbl_en) begin
            r_X <= p3_dbl_r_X;
            r_Y <= p3_dbl_r_Y;
            r_Z <= p3_dbl_r_Z;
            r_T <= p3_dbl_r_T;
        end else if (p2_dbl_en) begin
            r_X <= p2_dbl_r_X;
            r_Y <= p2_dbl_r_Y;
            r_Z <= p2_dbl_r_Z;
            r_T <= p2_dbl_r_T;
        end
    end
end


    // FSM state register
    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Next state logic with fixed loop termination
    always_comb begin
        select_en = 1'b0;
        ge_madd_en = 1'b0;
        p1p1_to_p3_en = 1'b0;
        p3_dbl_en = 1'b0;
        p1p1_to_p2_en = 1'b0;
        p2_dbl_en = 1'b0;
        
        case (state)
            IDLE:           next_state = start ? DECOMPOSE : IDLE;
            DECOMPOSE:      next_state = PACK_E;
            PACK_E:         next_state = CARRY_PROP;
            CARRY_PROP:     next_state = UNPACK_E;
            UNPACK_E:       next_state = INIT_P3_0;
            INIT_P3_0:      next_state = INIT_ODD_LOOP;
            INIT_ODD_LOOP:  next_state = SELECT_ODD;
            SELECT_ODD:     begin
                select_en = 1'b1;
                next_state = MADD_ODD;
            end
            MADD_ODD:       begin
                ge_madd_en = 1'b1;
                next_state = TO_P3_ODD;
            end
            TO_P3_ODD:      begin
                p1p1_to_p3_en = 1'b1;
                next_state = NEXT_ODD;
            end
            NEXT_ODD:       begin
                if (i >= 63) next_state = INIT_DBL;
                else next_state = SELECT_ODD;
            end
            INIT_DBL:       next_state = DBL1;
            DBL1:           begin
                p3_dbl_en = 1'b1;
                next_state = TO_P2_1;
            end
            TO_P2_1:        begin
                p1p1_to_p2_en = 1'b1;
                next_state = DBL2;
            end
            DBL2:           begin
                p2_dbl_en = 1'b1;
                next_state = TO_P2_2;
            end
            TO_P2_2:        begin
                p1p1_to_p2_en = 1'b1;
                next_state = DBL3;
            end
            DBL3:           begin
                p2_dbl_en = 1'b1;
                next_state = TO_P2_3;
            end
            TO_P2_3:        begin
                p1p1_to_p2_en = 1'b1;
                next_state = DBL4;
            end
            DBL4:           begin
                p2_dbl_en = 1'b1;
                next_state = TO_P3_DBL;
            end
            TO_P3_DBL:      begin
                p1p1_to_p3_en = 1'b1;
                next_state = INIT_EVEN_LOOP;
            end
            INIT_EVEN_LOOP: next_state = SELECT_EVEN;
            SELECT_EVEN:    begin
                select_en = 1'b1;
                next_state = MADD_EVEN;
            end
            MADD_EVEN:      begin
                ge_madd_en = 1'b1;
                next_state = TO_P3_EVEN;
            end
            TO_P3_EVEN:     begin
                p1p1_to_p3_en = 1'b1;
                next_state = NEXT_EVEN;
            end
            NEXT_EVEN:      begin
                if (i >= 62) next_state = DONE;
                else next_state = SELECT_EVEN;
            end
            DONE:           next_state = IDLE;
            default:        next_state = IDLE;
        endcase
    end

    // Main sequential logic
    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            i <= 0;
            done_reg <= 0;
            h_X_reg <= 0;
            h_Y_reg <= 0;
            h_Z_reg <= 0;
            h_T_reg <= 0;
            e_packed <= 0;
            s_X <= 0;
            s_Y <= 0;
            s_Z <= 0;
            s_T <= 0;
 
            for (int j = 0; j < 64; j++) begin
                e[j] <= 0;
            end

        end else begin
            case (state)
                IDLE: begin
                    done_reg <= 0;
                    if (start) begin
                        i <= 0;
                    end
                end
                
                DECOMPOSE: begin
                    for (int j = 0; j < 64; j++) begin
                        e[j] <= e_decomp[j];
                    end
                end
                
                PACK_E: begin
                    for (int j = 0; j < 64; j++) begin
                        e_packed[511 - 8*j -: 8] <= e[j];
                    end
                end
                
                CARRY_PROP: begin
                    // Result in e_prop_result
                end
                
                UNPACK_E: begin
                    for (int j = 0; j < 64; j++) begin
                        e[j] <= e_prop_result[511 - 8*j -: 8];
                    end
                end
                
                INIT_P3_0: begin
                    h_X_reg <= 320'h0;
                    h_Y_reg <= 320'h1;
                    h_Z_reg <= 320'h1;
                    h_T_reg <= 320'h0;
                end
                
                INIT_ODD_LOOP: begin
                    i <= 1;
                end
                
                SELECT_ODD: begin
                    // Selection happens in select_inst
                end
                
                MADD_ODD: begin
                    // ge_madd operation active
                end
                
                TO_P3_ODD: begin
                    if (p1p1_to_p3_en) begin
                        h_X_reg <= p3_X_next;
                        h_Y_reg <= p3_Y_next;
                        h_Z_reg <= p3_Z_next;
                        h_T_reg <= p3_T_next;
                    end
                end
                
                NEXT_ODD: begin
                    if (i<63) begin
                        i <= i + 2;
                    end
                end
                
                INIT_DBL: begin
                    // No action needed
                end
                
                DBL1: begin
                    // First doubling
                end
                
                TO_P2_1: begin
                    if (p1p1_to_p2_en) begin
                        s_X <= p2_X_next;
                        s_Y <= p2_Y_next;
                        s_Z <= p2_Z_next;
                    end
                end
                
                DBL2: begin
                    // Second doubling
                end
                
                TO_P2_2: begin
                    if (p1p1_to_p2_en) begin
                        s_X <= p2_X_next;
                        s_Y <= p2_Y_next;
                        s_Z <= p2_Z_next;
                    end
                end
                
                DBL3: begin
                    // Third doubling
                end
                
                TO_P2_3: begin
                    if (p1p1_to_p2_en) begin
                        s_X <= p2_X_next;
                        s_Y <= p2_Y_next;
                        s_Z <= p2_Z_next;
                    end
                end
                
                DBL4: begin
                    // Fourth doubling
                end
                
                TO_P3_DBL: begin
                    if (p1p1_to_p3_en) begin
                        h_X_reg <= p3_X_next;
                        h_Y_reg <= p3_Y_next;
                        h_Z_reg <= p3_Z_next;
                        h_T_reg <= p3_T_next;
                    end
                end
                
                INIT_EVEN_LOOP: begin
                    i <= 0;
                end
                
                SELECT_EVEN: begin
                    // Selection happens in select_inst
                end
                
                MADD_EVEN: begin
                    // ge_madd operation active
                end
                
                TO_P3_EVEN: begin
                    if (p1p1_to_p3_en) begin
                        h_X_reg <= p3_X_next;
                        h_Y_reg <= p3_Y_next;
                        h_Z_reg <= p3_Z_next;
                        h_T_reg <= p3_T_next;
                    end
                end
                
                NEXT_EVEN: begin
                    if(i<62) begin
                        i <= i + 2;
                    end
                end
                
                DONE: begin
                    done_reg <= 1;
                end
            endcase
        end
    end

    // Output assignments
    assign h_X = h_X_reg;
    assign h_Y = h_Y_reg;
    assign h_Z = h_Z_reg;
    assign h_T = h_T_reg;
    assign done = done_reg;
    
endmodule