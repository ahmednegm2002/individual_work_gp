module ge_double_scalarmult (
    input clk,
    input reset,
    input start,
    input [255:0] a,
    input [255:0] b,
    input signed [319:0] A_X, A_Y, A_Z, A_T, // Input point A
    output reg signed [319:0]  r_X, r_Y, r_Z, // Output point (ge_p2 format)
    output reg done
);

//----------------------------------------------------------
// Slide Modules (aslide/bslide)
//----------------------------------------------------------
wire slide_a_done, slide_b_done;
wire signed [4:0] aslide [0:255];
wire signed [4:0] bslide [0:255];

slide_rtl u_slide_a (
    .clk(clk),
    .rst(reset),
    .start(start),
    .a(a),
    .r(aslide),
    .done(slide_a_done)
);

slide_rtl u_slide_b (
    .clk(clk),
    .rst(reset),
    .start(start),
    .a(b),
    .r(bslide),
    .done(slide_b_done)
);


//----------------------------------------------------------
// Precomputed Bi Table (From base2.h)
//----------------------------------------------------------
// Wires to receive the Bi constants
    wire signed [0:319] Bi_YplusX;
    wire signed [0:319] Bi_YminusX;
    wire signed [0:319] Bi_Z;
    reg         [3:0]  bslide_idx;
    
    // Instantiate the ROM module
    bi_constants_rom bi_rom (
        .index(bslide_idx),
        .bi_yplus_x(Bi_YplusX),
        .bi_yminus_x(Bi_YminusX),
        .bi_z(Bi_Z)
    );
//----------------------------------------------------------
// Instantiate ge operations
//----------------------------------------------------------

// Declare Ai as signed arrays
reg signed [319:0] Ai_YplusX [0:7];
reg signed [319:0] Ai_YminusX [0:7];
reg signed [319:0] Ai_Z      [0:7];
reg signed [319:0] Ai_T2d    [0:7];

// Declare A2 (2*A) as signed registers
reg signed [319:0] A2_X, A2_Y, A2_Z, A2_T;

//-------------------------------------------------------------------------
//// Step 1: Convert A to cached format → Ai[0]
//-------------------------------------------------------------------------
ge_p3_to_cached u_conv0 (
    .p_X(A_X), .p_Y(A_Y), .p_Z(A_Z), .p_T(A_T),
    .r_YplusX(Ai_YplusX[0]),
    .r_YminusX(Ai_YminusX[0]),
    .r_Z(Ai_Z[0]),
    .r_T2d(Ai_T2d[0])
);

//-------------------------------------------------------------------------
//// Step 2: Compute A2 = ge_p1p1_to_p3( ge_p3_dbl(A) )
//-------------------------------------------------------------------------
wire signed [319:0] dbl_X_init, dbl_Y_init, dbl_Z_init, dbl_T_init;

ge_p3_dbl u_dbl (
    .p_X(A_X), .p_Y(A_Y), .p_Z(A_Z), .p_T(A_T),
    .r_X(dbl_X_init), .r_Y(dbl_Y_init), .r_Z(dbl_Z_init), .r_T(dbl_T_init)
);

ge_p1p1_to_p3 u_convA2 (
    .p_X(dbl_X_init), .p_Y(dbl_Y_init), .p_Z(dbl_Z_init), .p_T(dbl_T_init),
    .r_X(A2_X), .r_Y(A2_Y), .r_Z(A2_Z), .r_T(A2_T)
);

//-------------------------------------------------------------------------
//// Step 3: Compute Ai[1] to Ai[7] (Unrolled)
//-------------------------------------------------------------------------

// Compute Ai[1]
wire signed [319:0] add1_X, add1_Y, add1_Z, add1_T;
wire signed [319:0] conv1_X, conv1_Y, conv1_Z, conv1_T;

ge_add u_add1 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[0]), .q_YminusX(Ai_YminusX[0]),
    .q_Z(Ai_Z[0]), .q_T2d(Ai_T2d[0]),
    .r_X(add1_X), .r_Y(add1_Y), .r_Z(add1_Z), .r_T(add1_T)
);

ge_p1p1_to_p3 u_convp3_1 (
    .p_X(add1_X), .p_Y(add1_Y), .p_Z(add1_Z), .p_T(add1_T),
    .r_X(conv1_X), .r_Y(conv1_Y), .r_Z(conv1_Z), .r_T(conv1_T)
);

ge_p3_to_cached u_conv1 (
    .p_X(conv1_X), .p_Y(conv1_Y), .p_Z(conv1_Z), .p_T(conv1_T),
    .r_YplusX(Ai_YplusX[1]),
    .r_YminusX(Ai_YminusX[1]),
    .r_Z(Ai_Z[1]),
    .r_T2d(Ai_T2d[1])
);

// Compute Ai[2]
wire signed [319:0] add2_X, add2_Y, add2_Z, add2_T;
wire signed[319:0] conv2_X, conv2_Y, conv2_Z, conv2_T;

ge_add u_add2 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[1]), .q_YminusX(Ai_YminusX[1]),
    .q_Z(Ai_Z[1]), .q_T2d(Ai_T2d[1]),
    .r_X(add2_X), .r_Y(add2_Y), .r_Z(add2_Z), .r_T(add2_T)
);

ge_p1p1_to_p3 u_convp3_2 (
    .p_X(add2_X), .p_Y(add2_Y), .p_Z(add2_Z), .p_T(add2_T),
    .r_X(conv2_X), .r_Y(conv2_Y), .r_Z(conv2_Z), .r_T(conv2_T)
);

ge_p3_to_cached u_conv2 (
    .p_X(conv2_X), .p_Y(conv2_Y), .p_Z(conv2_Z), .p_T(conv2_T),
    .r_YplusX(Ai_YplusX[2]),
    .r_YminusX(Ai_YminusX[2]),
    .r_Z(Ai_Z[2]),
    .r_T2d(Ai_T2d[2])
);

// Compute Ai[3]
wire signed [319:0] add3_X, add3_Y, add3_Z, add3_T;
wire signed [319:0] conv3_X, conv3_Y, conv3_Z, conv3_T;

ge_add u_add3 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[2]), .q_YminusX(Ai_YminusX[2]),
    .q_Z(Ai_Z[2]), .q_T2d(Ai_T2d[2]),
    .r_X(add3_X), .r_Y(add3_Y), .r_Z(add3_Z), .r_T(add3_T)
);

ge_p1p1_to_p3 u_convp3_3 (
    .p_X(add3_X), .p_Y(add3_Y), .p_Z(add3_Z), .p_T(add3_T),
    .r_X(conv3_X), .r_Y(conv3_Y), .r_Z(conv3_Z), .r_T(conv3_T)
);

ge_p3_to_cached u_conv3 (
    .p_X(conv3_X), .p_Y(conv3_Y), .p_Z(conv3_Z), .p_T(conv3_T),
    .r_YplusX(Ai_YplusX[3]),
    .r_YminusX(Ai_YminusX[3]),
    .r_Z(Ai_Z[3]),
    .r_T2d(Ai_T2d[3])
);

// Compute Ai[4]
wire signed [319:0] add4_X, add4_Y, add4_Z, add4_T;
wire signed [319:0] conv4_X, conv4_Y, conv4_Z, conv4_T;

ge_add u_add4 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[3]), .q_YminusX(Ai_YminusX[3]),
    .q_Z(Ai_Z[3]), .q_T2d(Ai_T2d[3]),
    .r_X(add4_X), .r_Y(add4_Y), .r_Z(add4_Z), .r_T(add4_T)
);

ge_p1p1_to_p3 u_convp3_4 (
    .p_X(add4_X), .p_Y(add4_Y), .p_Z(add4_Z), .p_T(add4_T),
    .r_X(conv4_X), .r_Y(conv4_Y), .r_Z(conv4_Z), .r_T(conv4_T)
);

ge_p3_to_cached u_conv4 (
    .p_X(conv4_X), .p_Y(conv4_Y), .p_Z(conv4_Z), .p_T(conv4_T),
    .r_YplusX(Ai_YplusX[4]),
    .r_YminusX(Ai_YminusX[4]),
    .r_Z(Ai_Z[4]),
    .r_T2d(Ai_T2d[4])
);

// Compute Ai[5]
wire signed [319:0] add5_X, add5_Y, add5_Z, add5_T;
wire signed [319:0] conv5_X, conv5_Y, conv5_Z, conv5_T;

ge_add u_add5 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[4]), .q_YminusX(Ai_YminusX[4]),
    .q_Z(Ai_Z[4]), .q_T2d(Ai_T2d[4]),
    .r_X(add5_X), .r_Y(add5_Y), .r_Z(add5_Z), .r_T(add5_T)
);

ge_p1p1_to_p3 u_convp3_5 (
    .p_X(add5_X), .p_Y(add5_Y), .p_Z(add5_Z), .p_T(add5_T),
    .r_X(conv5_X), .r_Y(conv5_Y), .r_Z(conv5_Z), .r_T(conv5_T)
);

ge_p3_to_cached u_conv5 (
    .p_X(conv5_X), .p_Y(conv5_Y), .p_Z(conv5_Z), .p_T(conv5_T),
    .r_YplusX(Ai_YplusX[5]),
    .r_YminusX(Ai_YminusX[5]),
    .r_Z(Ai_Z[5]),
    .r_T2d(Ai_T2d[5])
);

// Compute Ai[6]
wire signed [319:0] add6_X, add6_Y, add6_Z, add6_T;
wire signed [319:0] conv6_X, conv6_Y, conv6_Z, conv6_T;

ge_add u_add6 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[5]), .q_YminusX(Ai_YminusX[5]),
    .q_Z(Ai_Z[5]), .q_T2d(Ai_T2d[5]),
    .r_X(add6_X), .r_Y(add6_Y), .r_Z(add6_Z), .r_T(add6_T)
);

ge_p1p1_to_p3 u_convp3_6 (
    .p_X(add6_X), .p_Y(add6_Y), .p_Z(add6_Z), .p_T(add6_T),
    .r_X(conv6_X), .r_Y(conv6_Y), .r_Z(conv6_Z), .r_T(conv6_T)
);

ge_p3_to_cached u_conv6 (
    .p_X(conv6_X), .p_Y(conv6_Y), .p_Z(conv6_Z), .p_T(conv6_T),
    .r_YplusX(Ai_YplusX[6]),
    .r_YminusX(Ai_YminusX[6]),
    .r_Z(Ai_Z[6]),
    .r_T2d(Ai_T2d[6])
);

// Compute Ai[7]
wire signed [319:0] add7_X, add7_Y, add7_Z, add7_T;
wire signed [319:0] conv7_X, conv7_Y, conv7_Z, conv7_T;

ge_add u_add7 (
    .p_X(A2_X), .p_Y(A2_Y), .p_Z(A2_Z), .p_T(A2_T),
    .q_YplusX(Ai_YplusX[6]), .q_YminusX(Ai_YminusX[6]),
    .q_Z(Ai_Z[6]), .q_T2d(Ai_T2d[6]),
    .r_X(add7_X), .r_Y(add7_Y), .r_Z(add7_Z), .r_T(add7_T)
);

ge_p1p1_to_p3 u_convp3_7 (
    .p_X(add7_X), .p_Y(add7_Y), .p_Z(add7_Z), .p_T(add7_T),
    .r_X(conv7_X), .r_Y(conv7_Y), .r_Z(conv7_Z), .r_T(conv7_T)
);

ge_p3_to_cached u_conv7 (
    .p_X(conv7_X), .p_Y(conv7_Y), .p_Z(conv7_Z), .p_T(conv7_T),
    .r_YplusX(Ai_YplusX[7]),
    .r_YminusX(Ai_YminusX[7]),
    .r_Z(Ai_Z[7]),
    .r_T2d(Ai_T2d[7])
);

//----------------------------------------------------------
// FSM for Double Scalar Multiplication
//----------------------------------------------------------
// FSM state definitions
localparam IDLE = 0;
localparam INIT = 1;
localparam FIND_MSB = 2;
localparam DBL = 3;
localparam P1P1_TO_P3_A = 4;
localparam ADD_SUB_A = 5;
localparam P1P1_TO_P3_B = 6;
localparam ADD_SUB_B = 7;
localparam P1P1_TO_P2 = 8;
localparam UPDATE = 9;
localparam DONE_ST = 10;

reg [3:0] cs, ns; // Current state and next state
reg [7:0] i; // Bit index (255 downto 0)
reg signed [319:0] r_X_next, r_Y_next, r_Z_next ,r_T_next;

// Temporary registers for operations
wire signed [319:0] dbl_out_X, dbl_out_Y, dbl_out_Z, dbl_out_T;
wire signed [319:0] p3_temp_X, p3_temp_Y, p3_temp_Z, p3_temp_T;

// Add operation outputs
wire signed [319:0] add_a_X, add_a_Y, add_a_Z, add_a_T;
wire signed [319:0] sub_a_X, sub_a_Y, sub_a_Z, sub_a_T;

// Madd/Msub operation outputs
wire signed [319:0] madd_X, madd_Y, madd_Z, madd_T;
wire signed [319:0] msub_X, msub_Y, msub_Z, msub_T;

// Registers for intermediate point
reg signed [319:0] p3_X, p3_Y, p3_Z, p3_T;
reg signed [3:0] aslide_idx;

// Instantiate ge_p2_dbl for the doubling step
ge_p2_dbl u_p2_dbl (

    .p_X(r_X),
    .p_Y(r_Y),
    .p_Z(r_Z),
    .r_X(dbl_out_X),
    .r_Y(dbl_out_Y),
    .r_Z(dbl_out_Z),
    .r_T(dbl_out_T)
);

// Add a separate ge_p1p1_to_p3 instance for B operations
wire signed [319:0] p3_temp_B_X, p3_temp_B_Y, p3_temp_B_Z, p3_temp_B_T;

// Current instance for A operations
ge_p1p1_to_p3 u_p1p1_to_p3 (
    .p_X(dbl_out_X),
    .p_Y(dbl_out_Y),
    .p_Z(dbl_out_Z),
    .p_T(dbl_out_T),
    .r_X(p3_temp_X),
    .r_Y(p3_temp_Y),
    .r_Z(p3_temp_Z),
    .r_T(p3_temp_T)
);

// New instance for B operations
ge_p1p1_to_p3 u_p1p1_to_p3_B (
    .p_X(r_X_next),
    .p_Y(r_Y_next),
    .p_Z(r_Z_next),
    .p_T(r_T_next),
    .r_X(p3_temp_B_X),
    .r_Y(p3_temp_B_Y),
    .r_Z(p3_temp_B_Z),
    .r_T(p3_temp_B_T)
);

// Instantiate ge_add for the A-point addition
ge_add u_add_a (

    .p_X(p3_X),
    .p_Y(p3_Y),
    .p_Z(p3_Z),
    .p_T(p3_T),
    .q_YplusX(Ai_YplusX[aslide_idx]),
    .q_YminusX(Ai_YminusX[aslide_idx]),
    .q_Z(Ai_Z[aslide_idx]),
    .q_T2d(Ai_T2d[aslide_idx]),
    .r_X(add_a_X),
    .r_Y(add_a_Y),
    .r_Z(add_a_Z),
    .r_T(add_a_T)
);

// Instantiate ge_sub for the A-point subtraction
ge_sub u_sub_a (

    .p_X(p3_X),
    .p_Y(p3_Y),
    .p_Z(p3_Z),
    .p_T(p3_T),
    .q_YplusX(Ai_YplusX[aslide_idx]),
    .q_YminusX(Ai_YminusX[aslide_idx]),
    .q_Z(Ai_Z[aslide_idx]),
    .q_T2d(Ai_T2d[aslide_idx]),
    .r_X(sub_a_X),
    .r_Y(sub_a_Y),
    .r_Z(sub_a_Z),
    .r_T(sub_a_T)
);

// Instantiate ge_madd for the B-point addition
ge_madd u_madd (

    .p_X(p3_X),
    .p_Y(p3_Y),
    .p_Z(p3_Z),
    .p_T(p3_T),
    .q_yplusx(Bi_YplusX),
    .q_yminusx(Bi_YminusX),
    .q_xy2d(Bi_Z),
    .r_X(madd_X),
    .r_Y(madd_Y),
    .r_Z(madd_Z),
    .r_T(madd_T)
);

// Instantiate ge_msub for the B-point subtraction
ge_msub u_msub (

    .p_X(p3_X),
    .p_Y(p3_Y),
    .p_Z(p3_Z),
    .p_T(p3_T),
    .q_yplusx(Bi_YplusX),
    .q_yminusx(Bi_YminusX),
    .q_xy2d(Bi_Z),
    .r_X(msub_X),
    .r_Y(msub_Y),
    .r_Z(msub_Z),
    .r_T(msub_T)
);


wire [319:0] p1p1_to_p2_X, p1p1_to_p2_Y, p1p1_to_p2_Z;

ge_p1p1_to_p2 u_p1p1_to_p2 (

    .p_X(r_X_next),
    .p_Y(r_Y_next),
    .p_Z(r_Z_next),
    .p_T(r_T_next), // Not used in p2
    .r_X(p1p1_to_p2_X),
    .r_Y(p1p1_to_p2_Y),
    .r_Z(p1p1_to_p2_Z)
);



// State transition logic
always @(posedge clk or negedge reset) begin
    if (!reset) begin
        cs <= IDLE;
    end else begin
        cs <= ns;
    end
end


// Next state logic
always @(*) begin
    case (cs)
        IDLE: begin
            if (start) 
                ns = INIT;
            else
                ns = IDLE;
        end
        
        INIT: begin
            if (slide_a_done && slide_b_done)
                ns = FIND_MSB;
            else
                ns = INIT;
        end
        
        FIND_MSB: begin
            if (aslide[i] != 0 || bslide[i] != 0) 
                ns = DBL;
            else if (i == 0)
                ns = DONE_ST;
            else
                ns = FIND_MSB;
        end
        
        DBL: begin
            ns = P1P1_TO_P3_A;
        end
        
        P1P1_TO_P3_A: begin
            if (aslide[i] != 0)
                ns = ADD_SUB_A;
            else if (bslide[i] != 0)
                ns = P1P1_TO_P3_B;
            else
                ns = P1P1_TO_P2;
        end
        
        ADD_SUB_A: begin
            ns = P1P1_TO_P3_B;
        end
        
        P1P1_TO_P3_B: begin
            if (bslide[i] != 0)
                ns = ADD_SUB_B;
            else
                ns = P1P1_TO_P2;
        end
        
        ADD_SUB_B: begin
            ns = P1P1_TO_P2;
        end
        
        P1P1_TO_P2: begin
            ns = UPDATE;
        end
        
        UPDATE: begin
            if (i == 0)
                ns = DONE_ST;
            else
                ns = DBL;
        end
        
        DONE_ST: begin
            ns = IDLE;
        end
        
        default: ns = IDLE;
    endcase
end

// Datapath and control logic
always @(posedge clk or negedge  reset) begin
    if (!reset) begin
        // Initialize registers
        r_X <= 320'd0;
        r_Y <= {288'd0, 32'd1}; // Initialize Y to 1
        r_Z <= {288'd0, 32'd1}; // Initialize Z to 1
        r_X_next <= 320'd0;
        r_Y_next <= 320'd0;
        r_Z_next <= 320'd0;
        r_T_next <= 320'd0;
        i <= 8'd255;
        aslide_idx <= 4'd0;
        bslide_idx <= 4'd0;
        p3_X <= 320'd0;
        p3_Y <= 320'd0;
        p3_Z <= 320'd0;
        p3_T <= 320'd0;
        done <= 1'b0;
    end else begin
        case (cs)
            IDLE: begin
                done <= 1'b0;
                if (start) begin
                    i <= 8'd255;
                end
            end
            
            FIND_MSB: begin
                if (aslide[i] == 0 && bslide[i] == 0)
                    i <= i - 1;
            end
            
            DBL: begin
                // Double the current point
                r_X_next <= dbl_out_X;
                r_Y_next <= dbl_out_Y;
                r_Z_next <= dbl_out_Z;
                r_T_next <= dbl_out_T;
                
                // Prepare indices for potential A and B operations
                if (aslide[i] > 0)
                    aslide_idx <= (aslide[i] >> 1); // aslide[i]/2
                else if (aslide[i] < 0)
                    aslide_idx <= (-aslide[i]) >> 1; // (-aslide[i])/2
                
                if (bslide[i] > 0)
                    bslide_idx <= (bslide[i] >> 1); // bslide[i]/2
                else if (bslide[i] < 0)
                    bslide_idx <= (-bslide[i]) >> 1; // (-bslide[i])/2
            end
            
            P1P1_TO_P3_A: begin
                // Convert p1p1 to p3 for potential A operation
                p3_X <= p3_temp_X;
                p3_Y <= p3_temp_Y;
                p3_Z <= p3_temp_Z;
                p3_T <= p3_temp_T;
            end
            
            ADD_SUB_A: begin
                if (aslide[i] > 0) begin
                    // Addition case
                    r_X_next <= add_a_X;
                    r_Y_next <= add_a_Y;
                    r_Z_next <= add_a_Z;
                    r_T_next <= add_a_T;
                end else if (aslide[i] < 0) begin
                    // Subtraction case
                    r_X_next <= sub_a_X;
                    r_Y_next <= sub_a_Y;
                    r_Z_next <= sub_a_Z;
                    r_T_next <= sub_a_T;
                end
            end
            
            P1P1_TO_P3_B: begin
                // Convert p1p1 to p3 for potential B operation
                p3_X <= p3_temp_B_X;
                p3_Y <= p3_temp_B_Y;
                p3_Z <= p3_temp_B_Z;
                p3_T <= p3_temp_B_T;
            end
            
            ADD_SUB_B: begin
                if (bslide[i] > 0) begin
                    // Add B[bslide[i]/2]
                    r_X_next <= madd_X;
                    r_Y_next <= madd_Y;
                    r_Z_next <= madd_Z;
                    r_T_next <= madd_T;
                end else if (bslide[i] < 0) begin
                    // Subtract B[(-bslide[i])/2]
                    r_X_next <= msub_X;
                    r_Y_next <= msub_Y;
                    r_Z_next <= msub_Z;
                    r_T_next <= msub_T;
                end
            end
            
            P1P1_TO_P2: begin
                // Convert final p1p1 to p2 format
                r_X <= p1p1_to_p2_X;
                r_Y <= p1p1_to_p2_Y;
                r_Z <= p1p1_to_p2_Z;
            end
            
            UPDATE: begin
                if (i == 0) begin
                    // We're done with all bits
                    // Final result is already in r_X, r_Y, r_Z
                end else begin
                    i <= i - 1;
                end
            end
            
            DONE_ST: begin
                done <= 1'b1;
            end
            
            default: begin
                 r_X <= 320'd0;
        r_Y <= {288'd0, 32'd1}; // Initialize Y to 1
        r_Z <= {288'd0, 32'd1}; // Initialize Z to 1
        r_X_next <= 320'd0;
        r_Y_next <= 320'd0;
        r_Z_next <= 320'd0;
        r_T_next <= 320'd0;
        i <= 8'd255;
        aslide_idx <= 4'd0;
        bslide_idx <= 4'd0;
        p3_X <= 320'd0;
        p3_Y <= 320'd0;
        p3_Z <= 320'd0;
        p3_T <= 320'd0;
        done <= 1'b0;
            end

        endcase
    end
end
endmodule