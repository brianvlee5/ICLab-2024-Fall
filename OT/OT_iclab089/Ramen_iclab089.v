module Ramen(
    // Input Registers
    input clk, 
    input rst_n, 
    input in_valid,
    input selling,
    input portion, 
    input [1:0] ramen_type,

    // Output Signals
    output reg out_valid_order,
    output reg success,

    output reg out_valid_tot,
    output reg [27:0] sold_num,
    output reg [14:0] total_gain
);


//==============================================//
//             Parameter and Integer            //
//==============================================//

// ramen_type
parameter TONKOTSU = 0;
parameter TONKOTSU_SOY = 1;
parameter MISO = 2;
parameter MISO_SOY = 3;

// initial ingredient
parameter NOODLE_INIT = 12000;
parameter BROTH_INIT = 41000;
parameter TONKOTSU_SOUP_INIT =  9000;
parameter MISO_INIT = 1000;
parameter SOY_SAUSE_INIT = 1500;

//state
parameter IDLE = 4'd0;
parameter SELL = 4'd1;
parameter OUTPUT = 4'd2;
parameter SELL_IDLE = 4'd3;



//==============================================//
//                 reg declaration              //
//==============================================// 
reg [3:0] current_state, next_state;
reg [3:0] cntr;
reg delay;
reg delay_i;

reg [13:0] noodle_remain;
reg [13:0] t_soup_remain;
reg [15:0] broth_remain;
reg [9:0] miso_remain;
reg [10:0] soy_sause_remain;

reg [6:0] tonkotsu_sold, tonkotsu_soy_sold, miso_sold, miso_soy_sold;

reg [1:0] ramen_type_reg;
reg portion_reg;

reg success_wire;
reg success_reg;

reg [9:0] t_soup_minus, noodle_minus, broth_minus, soy_sause_minus, miso_minus;







//==============================================//
//                    Design                    //
//==============================================//

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        current_state <= 0;
    else begin
        current_state <= next_state;
    end
end

always @(*) begin
    case (current_state)
        IDLE: begin
            if(in_valid)
                next_state = SELL;
            else 
                next_state = IDLE;
        end
        SELL: begin
            if(delay) begin
                next_state = SELL_IDLE;
            end
            else
                next_state = SELL;
        end
        SELL_IDLE: begin
            if(in_valid)
                next_state = SELL;
            else if(selling == 1)
                next_state = SELL_IDLE;
            else
                next_state = OUTPUT;
        end
        OUTPUT: next_state = IDLE;
        default: next_state = IDLE; 
    endcase 
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        delay <= 0;
    else begin
        if(current_state == SELL) begin
            delay <= 1;
        end
        else
            delay <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        delay_i <= 0;
    else begin
        if(current_state == SELL_IDLE) begin
            delay_i <= 1;
        end
        else
            delay_i <= 0;
    end
end


//==============================================//
//                    calculate
//==============================================//

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        portion_reg <= 0;
    else begin
        if(current_state == SELL && delay == 0)
            portion_reg <= portion;
        else
            portion_reg <= portion_reg;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        ramen_type_reg <= 0;
    else begin
        if((current_state == IDLE || current_state == SELL_IDLE)&& in_valid)
            ramen_type_reg <= ramen_type;
        else
            ramen_type_reg <= ramen_type_reg;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        noodle_remain        <= 0;
        broth_remain         <= 0;
        t_soup_remain        <= 0;
        miso_remain          <= 0;
        soy_sause_remain     <= 0;
    end
    else begin
        case(current_state)
            IDLE: begin
                noodle_remain        <= NOODLE_INIT;
                broth_remain         <= BROTH_INIT;
                t_soup_remain        <= TONKOTSU_SOUP_INIT;
                miso_remain          <= MISO_INIT;
                soy_sause_remain     <= SOY_SAUSE_INIT;
            end
            SELL: begin
                if(delay && success_wire) begin
                    noodle_remain        <= noodle_remain - noodle_minus; 
                    broth_remain         <= broth_remain - broth_minus; 
                    t_soup_remain        <= t_soup_remain - t_soup_minus; 
                    miso_remain          <= miso_remain - miso_minus; 
                    soy_sause_remain     <= soy_sause_remain - soy_sause_minus; 
                end
                else begin
                    noodle_remain        <= noodle_remain;
                    broth_remain         <= broth_remain;
                    t_soup_remain        <= t_soup_remain;
                    miso_remain          <= miso_remain;
                    soy_sause_remain     <= soy_sause_remain;
                end
            end
            default: begin
                noodle_remain        <= noodle_remain;
                broth_remain         <= broth_remain;
                t_soup_remain        <= t_soup_remain;
                miso_remain          <= miso_remain;
                soy_sause_remain     <= soy_sause_remain;
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        tonkotsu_sold     <= 0;
        tonkotsu_soy_sold <= 0;
        miso_sold         <= 0;
        miso_soy_sold     <= 0;
    end
    else begin
        if(current_state == SELL && delay && success_wire) begin
            case(ramen_type_reg)
                2'b00: tonkotsu_sold <= tonkotsu_sold + 1;
                2'b01: tonkotsu_soy_sold <= tonkotsu_soy_sold + 1;
                2'b10: miso_sold <= miso_sold + 1;
                2'b11: miso_soy_sold <= miso_soy_sold + 1;
                default: begin
                    tonkotsu_sold     <= tonkotsu_sold;
                    tonkotsu_soy_sold <= tonkotsu_soy_sold;
                    miso_sold         <= miso_sold;
                    miso_soy_sold     <= miso_soy_sold;
                end
            endcase
        end
        else if(current_state == IDLE) begin
            tonkotsu_sold     <= 0;
            tonkotsu_soy_sold <= 0;
            miso_sold         <= 0;
            miso_soy_sold     <= 0;
        end
        else begin
            tonkotsu_sold     <= tonkotsu_sold;
            tonkotsu_soy_sold <= tonkotsu_soy_sold;
            miso_sold         <= miso_sold;
            miso_soy_sold     <= miso_soy_sold;
        end
    end
end


always @(*) begin
    if(current_state == SELL && delay) begin
        if(portion_reg == 0)
            noodle_minus = 100;
        else
            noodle_minus = 150;
    end
    else
        noodle_minus = 0;
end


always @(*) begin
    if(current_state == SELL && delay) begin
        case({portion_reg, ramen_type_reg})
            3'b000: broth_minus = 300;
            3'b001: broth_minus = 300;
            3'b010: broth_minus = 400;
            3'b011: broth_minus = 300;
            3'b100: broth_minus = 500;
            3'b101: broth_minus = 500;
            3'b110: broth_minus = 650;
            3'b111: broth_minus = 500;
            default: broth_minus = 0;
        endcase
    end
    else
        broth_minus = 0;
end

always @(*) begin
    if(current_state == SELL && delay) begin
        case({portion_reg, ramen_type_reg})
            3'b000: t_soup_minus = 150;
            3'b001: t_soup_minus = 100;
            3'b010: t_soup_minus = 0;
            3'b011: t_soup_minus = 70;
            3'b100: t_soup_minus = 200;
            3'b101: t_soup_minus = 150;
            3'b110: t_soup_minus = 0;
            3'b111: t_soup_minus = 100;
            default: t_soup_minus = 0;
        endcase
    end
    else
        t_soup_minus = 0;
end

always @(*) begin
    if(current_state == SELL && delay) begin
        case({portion_reg, ramen_type_reg})
            3'b000: soy_sause_minus = 0;
            3'b001: soy_sause_minus = 30;
            3'b010: soy_sause_minus = 0;
            3'b011: soy_sause_minus = 15;
            3'b100: soy_sause_minus = 0;
            3'b101: soy_sause_minus = 50;
            3'b110: soy_sause_minus = 0;
            3'b111: soy_sause_minus = 25;
            default: soy_sause_minus = 0;
        endcase
    end
    else
        soy_sause_minus = 0;
end


always @(*) begin
    if(current_state == SELL && delay) begin
        case({portion_reg, ramen_type_reg})
            3'b000: miso_minus = 0;
            3'b001: miso_minus = 0;
            3'b010: miso_minus = 30;
            3'b011: miso_minus = 15;
            3'b100: miso_minus = 0;
            3'b101: miso_minus = 0;
            3'b110: miso_minus = 50;
            3'b111: miso_minus = 25;
            default: miso_minus = 0;
        endcase
    end
    else
        miso_minus = 0;
end

always @(*) begin
    if(current_state == SELL && delay) begin
        case({portion_reg, ramen_type_reg})
            3'b000: begin
                if(noodle_remain >= 100 && broth_remain >= 300 && t_soup_remain >= 150)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b001: begin
                if(noodle_remain >= 100 && broth_remain >= 300 && t_soup_remain >= 100 && soy_sause_remain >= 30)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b010: begin
                if(noodle_remain >= 100 && broth_remain >= 400 && t_soup_remain >= 0 && soy_sause_remain >= 0 && miso_remain >= 30)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b011: begin
                if(noodle_remain >= 100 && broth_remain >= 300 && t_soup_remain >= 70 && soy_sause_remain >= 15 && miso_remain >= 15)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b100: begin
                if(noodle_remain >= 150 && broth_remain >= 500 && t_soup_remain >= 200 && soy_sause_remain >= 0 && miso_remain >= 0)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b101: begin
                if(noodle_remain >= 150 && broth_remain >= 500 && t_soup_remain >= 150 && soy_sause_remain >= 50 && miso_remain >= 0)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b110: begin
                if(noodle_remain >= 150 && broth_remain >= 650 && t_soup_remain >= 0 && soy_sause_remain >= 0 && miso_remain >= 50)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            3'b111: begin
                if(noodle_remain >= 150 && broth_remain >= 500 && t_soup_remain >= 100 && soy_sause_remain >= 25 && miso_remain >= 25)
                    success_wire = 1;
                else
                    success_wire = 0;
            end
            default: success_wire = 0;
        endcase
    end
    else begin
        success_wire = 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        success_reg <= 0;
    else
        success_reg <= success_wire;
end


//==============================================//
//                    Output
//==============================================//
always @(*) begin
    if(current_state == OUTPUT)
        sold_num = {tonkotsu_sold, tonkotsu_soy_sold, miso_sold, miso_soy_sold};
    else
        sold_num = 0;
end

always @(*) begin
    if(current_state == SELL_IDLE && delay_i == 0)
        success = success_reg; 
    else
        success = 0;
end

always @(*) begin
    if(current_state == OUTPUT) begin
        total_gain = tonkotsu_sold * 200 + tonkotsu_soy_sold * 250 + miso_sold * 200 + miso_soy_sold * 250;
    end
    else
        total_gain = 0;
end

always @(*) begin
    if(current_state == SELL_IDLE && delay_i == 0) 
        out_valid_order = 1;
    else
        out_valid_order = 0;
end

always @(*) begin
    if(current_state == OUTPUT) 
        out_valid_tot = 1;
    else
        out_valid_tot = 0;
end


endmodule
