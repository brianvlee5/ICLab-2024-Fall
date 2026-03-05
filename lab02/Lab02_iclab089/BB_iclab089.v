module BB(
    //Input Ports
    input clk,
    input rst_n,
    input in_valid,
    input [1:0] inning,   // Current inning number
    input half,           // 0: top of the inning, 1: bottom of the inning
    input [2:0] action,   // Action code

    //Output Ports
    output reg out_valid,  // Result output valid
    output reg [7:0] score_A,  // Score of team A (guest team)
    output reg [7:0] score_B,  // Score of team B (home team)
    output reg [1:0] result    // 0: Team A wins, 1: Team B wins, 2: Darw
);

//==============================================//
//             Action Memo for Students         //
// Action code interpretation:
// 3’d0: Walk (BB)
// 3’d1: 1H (single hit)
// 3’d2: 2H (double hit)
// 3’d3: 3H (triple hit)
// 3’d4: HR (home run)
// 3’d5: Bunt (short hit)
// 3’d6: Ground ball
// 3’d7: Fly ball
//==============================================//

//==============================================//
//             Parameter and Integer            //
//==============================================//
// State declaration for FSM
// Example: parameter IDLE = 3'b000;
parameter IDLE = 3'd0;
parameter ACTION = 3'd1;
parameter ACTION_B_WIN = 3'd2;
parameter ACTION_LAST = 3'd3;
parameter SWITCH_SIDE = 3'd4;
parameter ENDGAME = 3'd5;


//==============================================//
//                 reg declaration              //
//==============================================//
reg [2:0] current_state, next_state;
reg [1:0] out_count;
reg [2:0] base;
reg [2:0] s_A, s_B;
reg [3:0] score_A_tmp;
reg [2:0] score_B_tmp;
reg will_out;


//==============================================//
//             Current State Block              //
//==============================================//

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        current_state <= IDLE;
    end
    else begin
        current_state <= next_state;
    end
end


//==============================================//
//              Next State Block                //
//==============================================//

always @(*) begin
    case (current_state) 
        IDLE: begin
            if (in_valid)
                next_state = ACTION;
            else
                next_state = IDLE;
        end
        ACTION: begin
            next_state = (will_out) ? SWITCH_SIDE : ACTION;
        end
        ACTION_B_WIN: begin
            next_state = (will_out) ? SWITCH_SIDE : ACTION_B_WIN;
        end
        SWITCH_SIDE: begin
            if(!in_valid)
                next_state = ENDGAME;
            else if(inning == 3 && half) begin
                if(score_A_tmp<score_B_tmp)
                    next_state = ACTION_B_WIN;
                else
                    next_state = ACTION;
            end
            else 
                next_state = ACTION;

        end
        ENDGAME: begin
            next_state = IDLE;
        end
        default: begin
            next_state = IDLE;
        end
    endcase
end

//always @(*) begin
//    case (current_state) 
//        IDLE: begin
//            if (in_valid)
//                next_state = ACTION;
//            else
//                next_state = IDLE;
//        end
//        ACTION: begin
//            if(fin_inning) begin
//                if (inning == 3 && half == 1 && score_A<score_B)//bottom of inning 3
//                    next_state = ACTION_B_WIN;
//                else if(inning == 3 && half == 1)
//                    next_state = ACTION_LAST;
//                else
//                    next_state = ACTION;
//            end
//            else
//                next_state = ACTION;
//        end
//        ACTION_B_WIN: begin
//            if(fin_inning)
//                next_state = ENDGAME;
//            else
//                next_state = ACTION_B_WIN;
//        end
//        ACTION_LAST: begin
//            if(fin_inning)
//                next_state = ENDGAME;
//            else
//                next_state = ACTION_LAST;
//        end
//        ENDGAME: begin
//            next_state = IDLE;
//        end
//        default: begin
//            next_state = IDLE;
//        end
//    endcase
//end

//==============================================//
//             Base and Score Logic             //
//==============================================//
// Handle base runner movements and score calculation.
// Update bases and score depending on the action:
// Example: Walk, Hits (1H, 2H, 3H), Home Runs, etc.
//base

always @(posedge clk) begin
    if(in_valid) begin
        case(current_state)
            SWITCH_SIDE: begin
                case(action)
                    3'd0: begin // Walk
                        base <= 3'b001;
                    end
                    3'd1: begin // Single
                        base <= 3'b001;
                    end
                    3'd2: begin // Double
                        base <= 3'b010;
                    end
                    3'd3: begin // Triple
                        base <= 3'b100;
                    end
                    default: base <= 3'b000;  // For other cases, keep base unchanged
                endcase
            end
            default: begin
                case(action)
                    3'd0: begin // Walk
                        case(base)
                            3'b000: base <= 3'b001;
                            3'b001: base <= 3'b011;
                            3'b010: base <= 3'b011;
                            3'b011: base <= 3'b111;
                            3'b100: base <= 3'b101;
                            3'b101: base <= 3'b111;
                            3'b110: base <= 3'b111;
                            3'b111: base <= 3'b111;
                            default: base <= base;
                        endcase
                    end
                    3'd1: begin // Single
                        if(out_count == 2) begin
                            base <= {base[0], 2'b01};
                        end
                        else begin
                            base <= {base[1:0], 1'b1};
                        end
                    end
                    3'd2: begin // Double
                        if(out_count == 2) begin
                            base <= 3'b010;
                        end
                        else begin
                            base <= {base[0], 2'b10};
                        end
                    end
                    3'd3: begin // Triple
                        base <= 3'b100;
                    end
                    3'd4: begin // Home Run
                        base <= 3'b000;
                    end
                    3'd5: begin // Bunt
                        base <= base << 1;
                    end
                    3'd6: begin // Ground Ball
                        base <= {base[1], 2'b00};
                    end
                    3'd7: begin // Fly Ball
                        base <= {1'b0, base[1:0]};
                    end
                    default: base <= base;  // For other cases, keep base unchanged
                endcase

            end
        endcase
    end
    else begin
        base <= 3'b000;
    end
end




//score_A
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        score_A_tmp <= 0;
    else if(out_valid)
        score_A_tmp <= 0;
    else
        score_A_tmp <= score_A_tmp + s_A;
end

assign score_A = score_A_tmp;

always @(*) begin
    if(in_valid && !half) begin
        case(current_state) 
            IDLE, SWITCH_SIDE: begin
                s_A = action == 3'd4;
            end
            ACTION: begin
                case(action)
                    3'd0: begin // Walk
                        case(base)
                            3'b111: s_A = 1;
                            default: s_A = 0;
                        endcase
                    end
                    3'd1: begin // Single
                        if(out_count == 2) begin
                            case(base)
                                3'b010: s_A = 1;
                                3'b011: s_A = 1;
                                3'b100: s_A = 1;
                                3'b101: s_A = 1;
                                3'b110: s_A = 2;
                                3'b111: s_A = 2;
                                default: s_A = 0;
                            endcase
                        end
                        else begin
                            s_A = base[2];
                        end
                    end
                    3'd2: begin // Double
                        if(out_count == 2) begin
                            case(base)
                                3'b001: s_A = 1;
                                3'b010: s_A = 1;
                                3'b011: s_A = 2;
                                3'b100: s_A = 1;
                                3'b101: s_A = 2;
                                3'b110: s_A = 2;
                                3'b111: s_A = 3;
                                default: s_A = 0;
                            endcase
                        end
                        else begin
                            case(base)
                                3'b010: s_A = 1;
                                3'b011: s_A = 1;
                                3'b100: s_A = 1;
                                3'b101: s_A = 1;
                                3'b110: s_A = 2;
                                3'b111: s_A = 2;
                                default: s_A = 0;
                            endcase
                        end
                    end
                    3'd3: begin // Triple
                        case(base)
                            3'b001: s_A = 1;
                            3'b010: s_A = 1;
                            3'b011: s_A = 2;
                            3'b100: s_A = 1;
                            3'b101: s_A = 2;
                            3'b110: s_A = 2;
                            3'b111: s_A = 3;
                            default: s_A = 0;
                        endcase
                    end
                    3'd4: begin // Home Run
                        case(base)
                            3'b000: s_A = 1;
                            3'b001: s_A = 2;
                            3'b010: s_A = 2;
                            3'b011: s_A = 3;
                            3'b100: s_A = 2;
                            3'b101: s_A = 3;
                            3'b110: s_A = 3;
                            3'b111: s_A = 4;
                            default: s_A = 0;
                        endcase
                    end
                    3'd5: begin // Bunt
                        s_A = base[2];
                    end
                    3'd6: begin // Ground Ball
                        if(out_count == 0) begin
                            s_A = base[2];
                        end
                        else if(out_count == 1) begin
                            case(base)
                                3'b100: s_A = 1;
                                3'b110: s_A = 1;
                                default: s_A = 0;
                            endcase
                        end
                        else begin
                            s_A = 0;
                        end
                    end
                    3'd7: begin // Fly Ball
                        if(out_count == 2) begin
                            s_A = 0;
                        end
                        else begin
                            case(base)
                                3'b100: s_A = 1;
                                3'b101: s_A = 1;
                                3'b110: s_A = 1;
                                3'b111: s_A = 1;
                                default: s_A = 0;
                            endcase
                        end
                    end
                    default: s_A = 0;  // For other cases, keep base unchanged
                endcase
            end
            default: s_A = 0;
        endcase
    end
    else begin
        s_A = 0;
    end
     
end



always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        score_B_tmp <= 8'd0;
    else if(out_valid)
        score_B_tmp <= 8'd0;
    else
        score_B_tmp <= score_B_tmp + s_B;
end

assign score_B = score_B_tmp;

//score_B
always @(*) begin
    if(in_valid && half) begin
        case(current_state)
            SWITCH_SIDE: begin
                case(action)
                    3'd4: begin
                        s_B = (score_A_tmp<score_B_tmp) ? 0 : 1;
                    end
                    default: s_B = 0;
                endcase
            end
            ACTION: begin
                case(action)
                    3'd0: begin // Walk
                        case(base)
                            3'b111: s_B = 1;
                            default: s_B = 0;
                        endcase
                    end
                    3'd1: begin // Single
                        if(out_count == 2) begin
                            case(base)
                                3'b010: s_B = 1;
                                3'b011: s_B = 1;
                                3'b100: s_B = 1;
                                3'b101: s_B = 1;
                                3'b110: s_B = 2;
                                3'b111: s_B = 2;
                                default: s_B = 0;
                            endcase
                        end
                        else begin
                            s_B = base[2];
                        end
                    end
                    3'd2: begin // Double
                        if(out_count == 2) begin
                            case(base)
                                3'b001: s_B = 1;
                                3'b010: s_B = 1;
                                3'b011: s_B = 2;
                                3'b100: s_B = 1;
                                3'b101: s_B = 2;
                                3'b110: s_B = 2;
                                3'b111: s_B = 3;
                                default: s_B = 0;
                            endcase
                        end
                        else begin
                            case(base)
                                3'b010: s_B = 1;
                                3'b011: s_B = 1;
                                3'b100: s_B = 1;
                                3'b101: s_B = 1;
                                3'b110: s_B = 2;
                                3'b111: s_B = 2;
                                default: s_B = 0;
                            endcase
                        end
                    end
                    3'd3: begin // Triple
                        case(base)
                            3'b001: s_B = 1;
                            3'b010: s_B = 1;
                            3'b011: s_B = 2;
                            3'b100: s_B = 1;
                            3'b101: s_B = 2;
                            3'b110: s_B = 2;
                            3'b111: s_B = 3;
                            default: s_B = 0;
                        endcase
                    end
                    3'd4: begin // Home Run
                        case(base)
                            3'b000: s_B = 1;
                            3'b001: s_B = 2;
                            3'b010: s_B = 2;
                            3'b011: s_B = 3;
                            3'b100: s_B = 2;
                            3'b101: s_B = 3;
                            3'b110: s_B = 3;
                            3'b111: s_B = 4;
                            default: s_B = 0;
                        endcase
                    end
                    3'd5: begin // Bunt
                        s_B = base[2];
                    end
                    3'd6: begin // Ground Ball
                        if(out_count == 0) begin
                            s_B = base[2];
                        end
                        else if(out_count == 1) begin
                            case(base)
                                3'b100: s_B = 1;
                                3'b110: s_B = 1;
                                default: s_B = 0;
                            endcase
                        end
                        else begin
                            s_B = 0;
                        end
                    end
                    3'd7: begin // Fly Ball
                        if(out_count == 2) begin
                            s_B = 0;
                        end
                        else begin
                            s_B = base[2];
                        end
                    end
                    default: s_B = 0;  // For other cases, keep base unchanged
                endcase
            end
            default: s_B = 0;
        endcase
    end
    else 
        s_B = 0;
end

//always @(*) begin
//    if(!rst_n) begin 
//        s_B = 0;
//    end
//    else if(in_valid) begin
//        case(current_state) 
//            IDLE: begin
//                s_B = 0;
//            end
//            ACTION: begin
//                if(half) begin
//                    if(fin_inning) begin
//                        case(action)
//                            3'd4: begin
//                                if(!(inning == 3 && half == 1 && score_A<score_B))
//                                    s_B = 1;
//                            end
//                            default: s_B = 0;  // For other cases, keep base unchanged
//                        endcase
//                    end
//                    else begin
//                        case(action)
//                            3'd0: begin // Walk
//                                case(base)
//                                    3'b111: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            3'd1: begin // Single
//                                if(out_count == 2) begin
//                                    case(base)
//                                        3'b010: s_B = 1;
//                                        3'b011: s_B = 1;
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 1;
//                                        3'b110: s_B = 2;
//                                        3'b111: s_B = 2;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                                else begin
//                                    s_B = base[2];
//                                    case(base)
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 1;
//                                        3'b110: s_B = 1;
//                                        3'b111: s_B = 1;
//                                        default: s_B = 0;
//                                    endcase
//
//                                end
//                            end
//                            3'd2: begin // Double
//                                if(out_count == 2) begin
//                                    case(base)
//                                        3'b001: s_B = 1;
//                                        3'b010: s_B = 1;
//                                        3'b011: s_B = 2;
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 2;
//                                        3'b110: s_B = 2;
//                                        3'b111: s_B = 3;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                                else begin
//                                    case(base)
//                                        3'b010: s_B = 1;
//                                        3'b011: s_B = 1;
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 1;
//                                        3'b110: s_B = 2;
//                                        3'b111: s_B = 2;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                            end
//                            3'd3: begin // Triple
//                                case(base)
//                                    3'b001: s_B = 1;
//                                    3'b010: s_B = 1;
//                                    3'b011: s_B = 2;
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 2;
//                                    3'b110: s_B = 2;
//                                    3'b111: s_B = 3;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            3'd4: begin // Home Run
//                                case(base)
//                                    3'b000: s_B = 1;
//                                    3'b001: s_B = 2;
//                                    3'b010: s_B = 2;
//                                    3'b011: s_B = 3;
//                                    3'b100: s_B = 2;
//                                    3'b101: s_B = 3;
//                                    3'b110: s_B = 3;
//                                    3'b111: s_B = 4;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            3'd5: begin // Bunt
//                                case(base)
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 1;
//                                    3'b111: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            3'd6: begin // Ground Ball
//                                if(out_count == 0) begin
//                                    case(base)
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 1;
//                                        3'b110: s_B = 1;
//                                        3'b111: s_B = 1;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                                else if(out_count == 1) begin
//                                    case(base)
//                                        3'b100: s_B = 1;
//                                        3'b110: s_B = 1;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                                else begin
//                                    s_B = 0;
//                                end
//                            end
//                            3'd7: begin // Fly Ball
//                                if(out_count == 2) begin
//                                    s_B = 0;
//                                end
//                                else begin
//                                    case(base)
//                                        3'b100: s_B = 1;
//                                        3'b101: s_B = 1;
//                                        3'b110: s_B = 1;
//                                        3'b111: s_B = 1;
//                                        default: s_B = 0;
//                                    endcase
//                                end
//                            end
//                            default: s_B = 0;  // For other cases, keep base unchanged
//                        endcase
//                    end
//                end
//                else 
//                    s_B = 0;
//            end
//            ACTION_LAST: begin
//                if(half) begin
//                    case(action)
//                        3'd0: begin // Walk
//                            case(base)
//                                3'b111: s_B = 1;
//                                default: s_B = 0;
//                            endcase
//                        end
//                        3'd1: begin // Single
//                            if(out_count == 2) begin
//                                case(base)
//                                    3'b010: s_B = 1;
//                                    3'b011: s_B = 1;
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 2;
//                                    3'b111: s_B = 2;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            else begin
//                                case(base)
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 1;
//                                    3'b111: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//
//                            end
//                        end
//                        3'd2: begin // Double
//                            if(out_count == 2) begin
//                                case(base)
//                                    3'b001: s_B = 1;
//                                    3'b010: s_B = 1;
//                                    3'b011: s_B = 2;
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 2;
//                                    3'b110: s_B = 2;
//                                    3'b111: s_B = 3;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            else begin
//                                case(base)
//                                    3'b010: s_B = 1;
//                                    3'b011: s_B = 1;
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 2;
//                                    3'b111: s_B = 2;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                        end
//                        3'd3: begin // Triple
//                            case(base)
//                                3'b001: s_B = 1;
//                                3'b010: s_B = 1;
//                                3'b011: s_B = 2;
//                                3'b100: s_B = 1;
//                                3'b101: s_B = 2;
//                                3'b110: s_B = 2;
//                                3'b111: s_B = 3;
//                                default: s_B = 0;
//                            endcase
//                        end
//                        3'd4: begin // Home Run
//                            case(base)
//                                3'b000: s_B = 1;
//                                3'b001: s_B = 2;
//                                3'b010: s_B = 2;
//                                3'b011: s_B = 3;
//                                3'b100: s_B = 2;
//                                3'b101: s_B = 3;
//                                3'b110: s_B = 3;
//                                3'b111: s_B = 4;
//                                default: s_B = 0;
//                            endcase
//                        end
//                        3'd5: begin // Bunt
//                            case(base)
//                                3'b100: s_B = 1;
//                                3'b101: s_B = 1;
//                                3'b110: s_B = 1;
//                                3'b111: s_B = 1;
//                                default: s_B = 0;
//                            endcase
//                        end
//                        3'd6: begin // Ground Ball
//                            if(out_count == 0) begin
//                                case(base)
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 1;
//                                    3'b111: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            else if(out_count == 1) begin
//                                case(base)
//                                    3'b100: s_B = 1;
//                                    3'b110: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                            else begin
//                                s_B = 0;
//                            end
//                        end
//                        3'd7: begin // Fly Ball
//                            if(out_count == 2) begin
//                                s_B = 0;
//                            end
//                            else begin
//                                case(base)
//                                    3'b100: s_B = 1;
//                                    3'b101: s_B = 1;
//                                    3'b110: s_B = 1;
//                                    3'b111: s_B = 1;
//                                    default: s_B = 0;
//                                endcase
//                            end
//                        end
//                        default: s_B = 0;  // For other cases, keep base unchanged
//                    endcase
//                end
//                else 
//                    s_B = 0;
//            end
//            default: s_B = 0;
//        endcase
//    end
//    else begin
//        s_B = 0;
//    end
//end

always @(*) begin
    case(action) 
        3'd5, 3'd7: begin // Bunt
            will_out = (out_count >= 2) ? 1 : 0;
        end
        3'd6: begin // Ground Ball
            case(base[0])
                'd0: will_out = (out_count >= 2) ? 1 : 0;
                'd1: will_out = (out_count >= 1) ? 1 : 0;
                default: will_out = 0;
            endcase
        end
        default: will_out = 0;
    endcase
end


//out_count
always @(posedge clk) begin
    if(in_valid) begin
        case(current_state)
            SWITCH_SIDE: begin
                case(action) 
                    3'd5, 3'd6, 3'd7: begin // Bunt
                        out_count <= 1;
                    end
                    default: out_count <= 0;
                endcase
            end
            default: begin
                case(action) 
                    3'd5: begin // Bunt
                        out_count <= out_count + 2'd1;
                    end
                    3'd6: begin // Ground Ball
                        case(base[0])
                            1'b0: out_count <= out_count + 2'd1;
                            1'b1: out_count <= out_count + 2'd2;
                            default: out_count <= out_count;
                        endcase
                    end
                    3'd7: begin // Fly Ball
                        out_count <= out_count + 2'd1;
                    end
                    default: out_count <= out_count;
                endcase
            end
        endcase
    end
    else
        out_count <= 0;
end

//==============================================//
//                Output Block                  //
//==============================================//
// Decide when to set out_valid high, and output score_A, score_B, and result.
always @(*) begin
    if(!rst_n) 
        out_valid = 0;
    else begin
        out_valid = (current_state == ENDGAME) ? 1 : 0;
        //case(current_state)
        //    ENDGAME: begin
        //        out_valid = 1;
        //    end
        //    default: out_valid = 0;
        //endcase
    end
end

always @(*) begin
    if(!rst_n) 
        result = 2'd0;
    else begin
        if(score_A_tmp > score_B_tmp)
            result = 2'd0;
        else if(score_A_tmp < score_B_tmp)
            result = 2'd1;
        else
            result = 2'd2;
    end
end


endmodule
