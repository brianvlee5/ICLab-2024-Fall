module TMIP(
    // input signals
    clk,
    rst_n,
    in_valid, 
    in_valid2,
    
    image,
    template,
    image_size,
	action,
	
    // output signals
    out_valid,
    out_value
    );

input            clk, rst_n;
input            in_valid, in_valid2;

input      [7:0] image;
input      [7:0] template;
input      [1:0] image_size;
input      [2:0] action;

output reg       out_valid;
output reg       out_value;

//==================================================================
// parameter & integer
//==================================================================
parameter IDLE = 4'd8;
parameter READ_INPUT = 4'd9;
parameter GRAY_MAX = 4'd0;
parameter GRAY_AVG = 4'd1;
parameter GRAY_WEI = 4'd2;
parameter MAXPOOL = 4'd3;
parameter NEGATIVE = 4'd4;
parameter HORI_FLIP = 4'd5;
parameter IMAGE_FILTER = 4'd6;
parameter CROSS_CORR = 4'd7;
parameter ACTION_IDLE = 4'd10;
parameter READ_ACTION = 4'd11;



//==================================================================
// reg & wire
//==================================================================

reg [3:0] current_state, next_state;
reg [4:0] input_row_cntr, input_col_cntr, output_row_cntr, output_col_cntr;
reg [5:0] img_size, img_size_origin;

reg [7:0] max_reg, wei_reg;
reg [9:0] avg_reg;

reg [7:0] gray_mem_addr;
reg [23:0] gray_mem_do, gray_mem_di;
reg [7:0] template_reg [0:2][0:2];
reg gray_mem_web;

reg [7:0] image_reg [0:17][0:17];

reg [2:0] action_reg [0:7];
reg [2:0] action_reg_cntr;
reg delay_cntr;
reg [4:0] corr_cntr;
reg [4:0] out_cntr;
reg finish_out_cal;
reg start_out;

reg [19:0] res;
reg [19:0] res_output;

reg median_cntr;

reg [7:0] o1_reg, o2_reg, o4_reg, o5_reg, o6_reg, o7_reg, o8_reg; 
wire [7:0] o1, o2, o4, o5, o6, o7, o8, med_res;


//==================================================================
// design
//==================================================================

//=====================================================================
//                     State & counter
//=====================================================================

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        current_state <= IDLE;
    else 
        current_state <= next_state;
end

always @(*) begin
    case(current_state)
        IDLE: begin
            if(in_valid)
                next_state = READ_INPUT;
            else if(in_valid2)
                next_state = READ_ACTION;
            else 
                next_state = IDLE;
        end
        READ_INPUT: begin
            if(!in_valid)
                next_state = IDLE;
            else 
                next_state = READ_INPUT;
        end
        READ_ACTION: begin
            if(!in_valid2)
                next_state = ACTION_IDLE;
            else 
                next_state = READ_ACTION;
        end
        ACTION_IDLE: begin
            if(action_reg[0] != MAXPOOL)
                next_state = action_reg[0];
            else begin
                if(img_size == 4)
                    next_state = ACTION_IDLE;
                else
                    next_state = MAXPOOL;
            end
        end
        GRAY_AVG: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1)
                next_state = ACTION_IDLE;
            else
                next_state = GRAY_AVG;
        end
        GRAY_MAX: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1)
                next_state = ACTION_IDLE;
            else
                next_state = GRAY_MAX;
        end
        GRAY_WEI: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1)
                next_state = ACTION_IDLE;
            else
                next_state = GRAY_WEI;
        end
        MAXPOOL: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1)
                next_state = ACTION_IDLE;
            else
                next_state = MAXPOOL;
        end
        NEGATIVE, HORI_FLIP: begin
            next_state = ACTION_IDLE;
        end
        IMAGE_FILTER: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1 && median_cntr == 1)
                next_state = ACTION_IDLE;
            else
                next_state = IMAGE_FILTER;
        end
        CROSS_CORR: begin
            if(input_row_cntr == img_size-1 && input_col_cntr == img_size-1 && out_cntr == 19 && finish_out_cal)
                next_state = IDLE;
            else
                next_state = CROSS_CORR;
        end
        default: begin
            next_state = IDLE;
        end
    endcase 
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        img_size_origin <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid) begin
                    case(image_size)
                        0: img_size_origin <= 4;
                        1: img_size_origin <= 8;
                        2: img_size_origin <= 16;
                        default: img_size_origin <= 0;
                    endcase
                end
                else
                    img_size_origin <= img_size_origin;
            end
            default: img_size_origin <= img_size_origin;
        endcase
    end
end

//for recording image size
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        img_size <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid) begin
                    case(image_size)
                        0: img_size <= 4;
                        1: img_size <= 8;
                        2: img_size <= 16;
                        default: img_size <= 0;
                    endcase
                end
                else
                    img_size <= img_size;
            end
            ACTION_IDLE: begin
                if(action_reg[0] == MAXPOOL && img_size != 4)
                    img_size <= (img_size >> 1);
                else
                    img_size <= img_size;
            end
            READ_ACTION: begin//after output, the img_size may change because maxpool, so restore the imgsize for a new set of action
                img_size <= img_size_origin;
            end
            default: img_size <= img_size;
        endcase
    end
end

//for counting which col are input on now
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        input_col_cntr <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid)
                    input_col_cntr <= 1;
                else
                    input_col_cntr <= 0;
            end
            READ_INPUT: begin
                if(input_col_cntr < 2)
                    input_col_cntr <= input_col_cntr + 1;
                else
                    input_col_cntr <= 0;
            end
            GRAY_AVG, GRAY_MAX, GRAY_WEI: begin
                if(delay_cntr) begin
                    if(input_col_cntr < img_size-1)
                        input_col_cntr <= input_col_cntr + 1;
                    else
                        input_col_cntr <= 0;
                end
                else
                    input_col_cntr <= 0;
            end
            MAXPOOL: begin
                if(input_col_cntr < img_size-1)
                    input_col_cntr <= input_col_cntr + 1;
                else
                    input_col_cntr <= 0;
            end
            IMAGE_FILTER: begin
                if(delay_cntr) begin
                    if(input_col_cntr < img_size-1) begin
                        if(median_cntr == 1)
                            input_col_cntr <= input_col_cntr + 1;
                        else
                            input_col_cntr <= input_col_cntr;
                    end
                    else begin
                        if(median_cntr == 1)
                            input_col_cntr <= 0;
                        else
                            input_col_cntr <= input_col_cntr;
                    end
                end
                else
                    input_col_cntr <= 0;
            end
            CROSS_CORR: begin
                if(input_col_cntr < img_size-1) begin
                    if(corr_cntr == 19)
                        input_col_cntr <= input_col_cntr + 1;
                    else
                        input_col_cntr <= input_col_cntr;
                end
                else begin
                    if(corr_cntr == 19) begin
                        if(finish_out_cal)
                            input_col_cntr <= input_col_cntr;
                        else
                            input_col_cntr <= 0;
                    end
                    else
                        input_col_cntr <= input_col_cntr;
                end
            end
            default: begin
                input_col_cntr <= 0;
            end
        endcase
    end
end


always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        input_row_cntr <= 0;
    else begin
        case(current_state)
            IDLE: begin
                input_row_cntr <= 0;
            end
            READ_INPUT: begin
                if(input_row_cntr < 3) begin
                    if(input_col_cntr == 2)
                        input_row_cntr <= input_row_cntr + 1;
                    else
                        input_row_cntr <= input_row_cntr;
                end
                else
                    input_row_cntr <= input_row_cntr;
            end
            ACTION_IDLE: begin
                input_row_cntr <= 0;
            end
            GRAY_MAX, GRAY_AVG, GRAY_WEI: begin
                if(delay_cntr) begin
                    if(input_row_cntr < img_size-1) begin
                        if(input_col_cntr == img_size-1)
                            input_row_cntr <= input_row_cntr + 1;
                        else
                            input_row_cntr <= input_row_cntr;
                    end
                    else
                        input_row_cntr <= input_row_cntr;
                end
                else
                    input_row_cntr <= 0;
            end
            MAXPOOL: begin
                if(input_row_cntr < img_size-1) begin
                    if(input_col_cntr == img_size-1)
                        input_row_cntr <= input_row_cntr + 1;
                    else
                        input_row_cntr <= input_row_cntr;
                end
                else
                    input_row_cntr <= input_row_cntr;
            end
            IMAGE_FILTER: begin
                if(input_row_cntr < img_size-1) begin
                    if(input_col_cntr == img_size-1 && median_cntr == 1)
                        input_row_cntr <= input_row_cntr + 1;
                    else
                        input_row_cntr <= input_row_cntr;
                end
                else
                    input_row_cntr <= input_row_cntr;
            end
            CROSS_CORR: begin
                if(input_row_cntr < img_size-1) begin
                    if(input_col_cntr == img_size-1 && corr_cntr == 19)
                        input_row_cntr <= input_row_cntr + 1;
                    else
                        input_row_cntr <= input_row_cntr;
                end
                else
                    input_row_cntr <= input_row_cntr;
            end
            default: begin
                input_row_cntr <= 0;
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        delay_cntr <= 0;
    else begin
        case(current_state)
            IMAGE_FILTER, CROSS_CORR, GRAY_AVG, GRAY_MAX, GRAY_WEI: begin
                delay_cntr <= 1;
            end
            default: delay_cntr <= 0;
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        start_out <= 0;
    else begin
        case(current_state)
            CROSS_CORR: begin
                if(corr_cntr < 9 && !start_out)
                    start_out <= 0;
                else
                    start_out <= 1;
            end
            default: start_out <= 0;
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        out_cntr <= 0;
    else begin
        if(current_state == CROSS_CORR) begin
            if(start_out) begin//start output after start_out rise
                if(out_cntr < 19)
                    out_cntr <= out_cntr + 1;
                else
                    out_cntr <= 0;
            end
            else
                out_cntr <= 0;
        end
        else    
            out_cntr <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        corr_cntr <= 0;
    else begin
        if(current_state == CROSS_CORR) begin
            if(delay_cntr) begin
                if(corr_cntr < 19)
                    corr_cntr <= corr_cntr + 1;
                else
                    corr_cntr <= 0;
            end
            else
                corr_cntr <= 0;
        end
        else    
            corr_cntr <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        finish_out_cal <= 0;
    else begin
        if(current_state == CROSS_CORR) begin
            if(input_col_cntr == img_size-1 && input_row_cntr == img_size-1 && corr_cntr == 18)
                finish_out_cal <= 1;
            else
                finish_out_cal <= finish_out_cal;
        end
        else
            finish_out_cal <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        median_cntr <= 0;
    else begin
        if(current_state == IMAGE_FILTER && delay_cntr) begin
            median_cntr <= ~median_cntr;
        end
        else
            median_cntr <= 0;
    end
end

//=====================================================================
//                     Read Input
//=====================================================================

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        max_reg <= 0;
        avg_reg <= 0;
        wei_reg <= 0;
    end 
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid) begin
                    max_reg <= image;
                    avg_reg <= image;
                    wei_reg <= image >> 2;
                end
                else begin
                    max_reg <= 0; 
                    avg_reg <= 0; 
                    wei_reg <= 0; 
                end
            end
            READ_INPUT: begin
                case(input_col_cntr)
                    0: begin
                        max_reg <= image;
                        avg_reg <= image;
                        wei_reg <= image >> 2;
                    end
                    1: begin
                        max_reg <= Max(image, max_reg);
                        avg_reg <= avg_reg + image;
                        wei_reg <= wei_reg + (image >> 1);
                    end
                    2: begin
                        max_reg <= Max(image, max_reg);
                        avg_reg <= (avg_reg + image) / 3;
                        wei_reg <= wei_reg + (image >> 2);
                    end
                endcase
            end
            default: begin
                max_reg <= 0; 
                avg_reg <= 0; 
                wei_reg <= 0; 
            end
        endcase
    end
end

//=====================================================================
//                     Actions
//=====================================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<18; i+=1) begin
            for(integer j=0; j<18; j+=1) begin
                image_reg[i][j] <= 0;
            end
        end
    end
    else begin
        case(current_state)
            ACTION_IDLE: begin
                for(integer i=0; i<18; i+=1) begin
                    for(integer j=0; j<18; j+=1) begin
                        if(i > img_size-1 || j > img_size-1)
                            image_reg[i][j] <= 0;
                        else
                            image_reg[i][j] <= image_reg[i][j];
                    end
                end
            end
            GRAY_MAX: begin
                image_reg[input_row_cntr][input_col_cntr] <= gray_mem_do[23:16];
            end
            GRAY_AVG: begin
                image_reg[input_row_cntr][input_col_cntr] <= gray_mem_do[15:8];
            end
            GRAY_WEI: begin
                image_reg[input_row_cntr][input_col_cntr] <= gray_mem_do[7:0];
            end
            MAXPOOL: begin
                image_reg[input_row_cntr][input_col_cntr] <= Max_4(image_reg[(input_row_cntr<<1)][(input_col_cntr<<1)], image_reg[(input_row_cntr<<1)][(input_col_cntr<<1)+1], image_reg[(input_row_cntr<<1)+1][(input_col_cntr<<1)], image_reg[(input_row_cntr<<1)+1][(input_col_cntr<<1)+1]);
            end
            HORI_FLIP: begin
                case(img_size)
                    4: begin
                        // Swap column 0 with 3 and 1 with 2
                        for(integer i = 0; i < 4; i = i + 1) begin
                            image_reg[i][0] <= image_reg[i][3];
                            image_reg[i][3] <= image_reg[i][0];
                            image_reg[i][1] <= image_reg[i][2];
                            image_reg[i][2] <= image_reg[i][1];
                        end
                    end
                    8: begin
                        // Swap column 0 with 7, 1 with 6, 2 with 5, and 3 with 4
                        for(integer i = 0; i < 8; i = i + 1) begin
                            image_reg[i][0] <= image_reg[i][7];
                            image_reg[i][7] <= image_reg[i][0];
                            image_reg[i][1] <= image_reg[i][6];
                            image_reg[i][6] <= image_reg[i][1];
                            image_reg[i][2] <= image_reg[i][5];
                            image_reg[i][5] <= image_reg[i][2];
                            image_reg[i][3] <= image_reg[i][4];
                            image_reg[i][4] <= image_reg[i][3];
                        end
                    end
                    16: begin
                        // Swap column 0 with 15, 1 with 14, ..., 7 with 8
                        for(integer i = 0; i < 16; i = i + 1) begin
                            image_reg[i][0] <= image_reg[i][15];
                            image_reg[i][15] <= image_reg[i][0];
                            image_reg[i][1] <= image_reg[i][14];
                            image_reg[i][14] <= image_reg[i][1];
                            image_reg[i][2] <= image_reg[i][13];
                            image_reg[i][13] <= image_reg[i][2];
                            image_reg[i][3] <= image_reg[i][12];
                            image_reg[i][12] <= image_reg[i][3];
                            image_reg[i][4] <= image_reg[i][11];
                            image_reg[i][11] <= image_reg[i][4];
                            image_reg[i][5] <= image_reg[i][10];
                            image_reg[i][10] <= image_reg[i][5];
                            image_reg[i][6] <= image_reg[i][9];
                            image_reg[i][9] <= image_reg[i][6];
                            image_reg[i][7] <= image_reg[i][8];
                            image_reg[i][8] <= image_reg[i][7];
                        end
                    end
                    default: begin
                        for(integer i=0; i<18; i+=1) begin
                            for(integer j=0; j<18; j+=1) begin
                                image_reg[i][j] <= image_reg[i][j];
                            end
                        end
                    end
                endcase
            end
            NEGATIVE: begin
                for(integer i=0; i<18; i+=1) begin
                    for(integer j=0; j<18; j+=1) begin
                        image_reg[i][j] <= ~image_reg[i][j];
                    end
                end
            end
            IMAGE_FILTER: begin
                if(delay_cntr == 0) begin
                    for(integer i=0; i<18; i+=1) begin
                        for(integer j=0; j<18; j+=1) begin
                            if(i == 0 && j == 0)
                                image_reg[i][j] <= image_reg[0][0];
                            else if(i == 0 && j == img_size+1)
                                image_reg[i][j] <= image_reg[0][img_size-1];
                            else if(i == img_size+1 && j == 0)
                                image_reg[i][j] <= image_reg[img_size-1][0];
                            else if(i == img_size+1 && j == img_size+1)
                                image_reg[i][j] <= image_reg[img_size-1][img_size-1];
                            else if(i == 0)
                                image_reg[i][j] <= image_reg[i][j-1];
                            else if(i == img_size+1)
                                image_reg[i][j] <= image_reg[i-2][j-1];
                            else if(j == 0)
                                image_reg[i][j] <= image_reg[i-1][j];
                            else if(j == img_size+1)
                                image_reg[i][j] <= image_reg[i-1][j-2];
                            else if(i <= img_size && j <= img_size)
                                image_reg[i][j] <= image_reg[i-1][j-1];
                            else
                                image_reg[i][j] <= 0;
                        end
                    end
                end
                else begin
                    if(median_cntr)
                        image_reg[input_row_cntr][input_col_cntr] <= med_res;
                    else
                        image_reg[input_row_cntr][input_col_cntr] <= image_reg[input_row_cntr][input_col_cntr];
                    //image_reg[input_row_cntr][input_col_cntr] <= median_9_ver2(
                    //    image_reg[input_row_cntr][input_col_cntr],
                    //    image_reg[input_row_cntr][input_col_cntr+1],
                    //    image_reg[input_row_cntr][input_col_cntr+2],
                    //    image_reg[input_row_cntr+1][input_col_cntr],
                    //    image_reg[input_row_cntr+1][input_col_cntr+1],
                    //    image_reg[input_row_cntr+1][input_col_cntr+2],
                    //    image_reg[input_row_cntr+2][input_col_cntr],
                    //    image_reg[input_row_cntr+2][input_col_cntr+1],
                    //    image_reg[input_row_cntr+2][input_col_cntr+2]
                    //);
                end
            end
            CROSS_CORR: begin
                if(delay_cntr == 0) begin
                    for(integer i=0; i<18; i+=1) begin
                        for(integer j=0; j<18; j+=1) begin
                            if(i == 0 && j == 0)
                                image_reg[i][j] <= 0;
                            else if(i == 0 && j == img_size+1)
                                image_reg[i][j] <= 0;
                            else if(i == img_size+1 && j == 0)
                                image_reg[i][j] <= 0;
                            else if(i == img_size+1 && j == img_size+1)
                                image_reg[i][j] <= 0;
                            else if(i == 0)
                                image_reg[i][j] <= 0;
                            else if(i == img_size+1)
                                image_reg[i][j] <= 0;
                            else if(j == 0)
                                image_reg[i][j] <= 0;
                            else if(j == img_size+1)
                                image_reg[i][j] <= 0;
                            else if(i <= img_size && j <= img_size)
                                image_reg[i][j] <= image_reg[i-1][j-1];
                            else
                                image_reg[i][j] <= 0;
                        end
                    end
                end
                else begin
                    for(integer i=0; i<18; i+=1) begin
                        for(integer j=0; j<18; j+=1) begin
                            image_reg[i][j] <= image_reg[i][j];
                        end
                    end
                end
            end
            default: begin
                for(integer i=0; i<18; i+=1) begin
                    for(integer j=0; j<18; j+=1) begin
                        image_reg[i][j] <= 0;
                    end
                end
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer i=0; i<3; i+=1) begin
            for(integer j=0; j<3; j+=1) begin
                template_reg[i][j] <= 0;
            end
        end
    end
    else if(in_valid && input_col_cntr < 3) begin
        template_reg[input_row_cntr][input_col_cntr] <= template;
    end
    else begin
        for(integer i=0; i<3; i+=1) begin
            for(integer j=0; j<3; j+=1) begin
                template_reg[i][j] <= template_reg[i][j];
            end
        end
    end
end

//=====================================================================
//                     Action Idle
//=====================================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<8; i+=1) begin
            action_reg[i] <= 0;
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid2)
                    action_reg[action_reg_cntr] <= action;//store the action
                else begin
                    for(integer i=0; i<8; i+=1) begin
                        action_reg[i] <= 0;
                    end
                end
            end
            READ_ACTION: begin
                if(in_valid2)
                    action_reg[action_reg_cntr] <= action;//store the action
                else begin
                    for(integer i=0; i<8; i+=1) begin
                        action_reg[i] <= action_reg[i];
                    end
                end
            end
            ACTION_IDLE: begin
                action_reg <= {action_reg[1:7], 3'd0};//shift the action reg
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        action_reg_cntr <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid2)
                    action_reg_cntr <= 1;
                else
                    action_reg_cntr <= 0;
            end
            READ_ACTION: begin
                if(in_valid2)
                    action_reg_cntr <= action_reg_cntr + 1;
                else
                    action_reg_cntr <= action_reg_cntr;
            end
            default: begin
                action_reg_cntr <= 0;
            end
        endcase
    end
end


//=====================================================================
//                     SRAMs
//=====================================================================
MEM_GRAY_256_24  Gray_mem(
    .A0(gray_mem_addr[0]), .A1(gray_mem_addr[1]), .A2(gray_mem_addr[2]), 
    .A3(gray_mem_addr[3]), .A4(gray_mem_addr[4]), .A5(gray_mem_addr[5]), 
    .A6(gray_mem_addr[6]), .A7(gray_mem_addr[7]),
    
    .DO0(gray_mem_do[0]), .DO1(gray_mem_do[1]), .DO2(gray_mem_do[2]), 
    .DO3(gray_mem_do[3]), .DO4(gray_mem_do[4]), .DO5(gray_mem_do[5]), 
    .DO6(gray_mem_do[6]), .DO7(gray_mem_do[7]), .DO8(gray_mem_do[8]), 
    .DO9(gray_mem_do[9]), .DO10(gray_mem_do[10]), .DO11(gray_mem_do[11]), 
    .DO12(gray_mem_do[12]), .DO13(gray_mem_do[13]), .DO14(gray_mem_do[14]), 
    .DO15(gray_mem_do[15]), .DO16(gray_mem_do[16]), .DO17(gray_mem_do[17]), 
    .DO18(gray_mem_do[18]), .DO19(gray_mem_do[19]), .DO20(gray_mem_do[20]), 
    .DO21(gray_mem_do[21]), .DO22(gray_mem_do[22]), .DO23(gray_mem_do[23]),
    
    .DI0(gray_mem_di[0]), .DI1(gray_mem_di[1]), .DI2(gray_mem_di[2]), 
    .DI3(gray_mem_di[3]), .DI4(gray_mem_di[4]), .DI5(gray_mem_di[5]), 
    .DI6(gray_mem_di[6]), .DI7(gray_mem_di[7]), .DI8(gray_mem_di[8]), 
    .DI9(gray_mem_di[9]), .DI10(gray_mem_di[10]), .DI11(gray_mem_di[11]), 
    .DI12(gray_mem_di[12]), .DI13(gray_mem_di[13]), .DI14(gray_mem_di[14]), 
    .DI15(gray_mem_di[15]), .DI16(gray_mem_di[16]), .DI17(gray_mem_di[17]), 
    .DI18(gray_mem_di[18]), .DI19(gray_mem_di[19]), .DI20(gray_mem_di[20]), 
    .DI21(gray_mem_di[21]), .DI22(gray_mem_di[22]), .DI23(gray_mem_di[23]), 
    
    .CK(clk), .WEB(gray_mem_web), .OE(1'b1), .CS(1'b1)
);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        gray_mem_addr <= 0;
    end
    else begin
        case(current_state)
            READ_INPUT: begin
                if(input_col_cntr == 0)//write in at counter = 0
                    gray_mem_addr <= gray_mem_addr + 1;
                else
                    gray_mem_addr <= gray_mem_addr;
            end
            GRAY_AVG, GRAY_MAX, GRAY_WEI: begin
                if(gray_mem_addr == 0)
                    gray_mem_addr <= 1;
                else
                    gray_mem_addr <= input_row_cntr * (img_size) + input_col_cntr + 2;
            end
            default: begin
                gray_mem_addr <= 0;
            end
        endcase
    end
end


//1 for read, 0 for write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        gray_mem_web <= 1;
    end
    else begin
        case(current_state)
            READ_INPUT: begin
                if(input_col_cntr == 2)//write in at counter = 0
                    gray_mem_web <= 0;
                else
                    gray_mem_web <= 1;
            end
            default: begin
                gray_mem_web <= 1;
            end
        endcase
    end
end

always @(*) begin
    case(current_state) 
        READ_INPUT: begin
            gray_mem_di = {max_reg, avg_reg[7:0], wei_reg};
        end
        default: begin
            gray_mem_di = 0;
        end
    endcase
end

//=====================================================================
//                     Output
//=====================================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        res <= 0;
    else begin
        if(current_state == CROSS_CORR) begin
            case(corr_cntr)
                0: res <= image_reg[input_row_cntr][input_col_cntr] * template_reg[0][0];
                1: res <= res + image_reg[input_row_cntr][input_col_cntr+1] * template_reg[0][1];
                2: res <= res + image_reg[input_row_cntr][input_col_cntr+2] * template_reg[0][2];
                3: res <= res + image_reg[input_row_cntr+1][input_col_cntr] * template_reg[1][0];
                4: res <= res + image_reg[input_row_cntr+1][input_col_cntr+1] * template_reg[1][1];
                5: res <= res + image_reg[input_row_cntr+1][input_col_cntr+2] * template_reg[1][2];
                6: res <= res + image_reg[input_row_cntr+2][input_col_cntr] * template_reg[2][0];
                7: res <= res + image_reg[input_row_cntr+2][input_col_cntr+1] * template_reg[2][1];
                8: res <= res + image_reg[input_row_cntr+2][input_col_cntr+2] * template_reg[2][2];
                default: res <= res;
            endcase
        end
        else
            res <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        res_output <= 0;
    else begin
        if(current_state == CROSS_CORR) begin
            case(corr_cntr)
                9: res_output <= res;
                default: res_output <= res_output;
            endcase
        end
        else
            res_output <= 0;
    end
end

always @(*) begin
    if(current_state == CROSS_CORR && start_out) begin
        out_valid = 1;
    end
    else
        out_valid = 0;
end

always @(*) begin
    if(current_state == CROSS_CORR && start_out) begin
        out_value = res_output[19-out_cntr];
    end
    else
        out_value = 0;
end


//=====================================================================
//                     Reg for Image filter
//=====================================================================

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        o1_reg <= 0;
        o2_reg <= 0;
        o4_reg <= 0;
        o5_reg <= 0;
        o6_reg <= 0;
        o7_reg <= 0;
        o8_reg <= 0;
    end
    else if(current_state == IMAGE_FILTER && median_cntr == 0)begin
        o1_reg <= o1;
        o2_reg <= o2;
        o4_reg <= o4;
        o5_reg <= o5;
        o6_reg <= o6;
        o7_reg <= o7;
        o8_reg <= o8;
    end
end


Median_filter_p1 mp1(
    image_reg[input_row_cntr][input_col_cntr],
    image_reg[input_row_cntr][input_col_cntr+1],
    image_reg[input_row_cntr][input_col_cntr+2],
    image_reg[input_row_cntr+1][input_col_cntr],
    image_reg[input_row_cntr+1][input_col_cntr+1],
    image_reg[input_row_cntr+1][input_col_cntr+2],
    image_reg[input_row_cntr+2][input_col_cntr],
    image_reg[input_row_cntr+2][input_col_cntr+1],
    image_reg[input_row_cntr+2][input_col_cntr+2],
    o1,
    o2,
    o4,
    o5,
    o6,
    o7,
    o8
);

Median_filter_p2 mp2(
    o1_reg,
    o2_reg,
    o4_reg,
    o5_reg,
    o6_reg,
    o7_reg,
    o8_reg,
    med_res
);

//=====================================================================
//                     Functions
//=====================================================================

function [7:0] Max(
    input [7:0] a,
    input [7:0] b
);
begin
    Max = (a>b) ? a : b;
end
endfunction

function [7:0] Max_4(
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d
);
begin
    reg [7:0] tmp, tmp2;

    tmp = (a>b) ? a : b;
    tmp2 = (c>d) ? c : d;
    Max_4 = (tmp>tmp2) ? tmp : tmp2;
end
endfunction

function [7:0] median_9(
    input [7:0] a0, a1, a2, a3, a4, a5, a6, a7, a8
);
    reg [7:0] sorted [8:0];  // Array to store the sorted elements
    reg [7:0] temp;
    integer i, j;

    begin
        // Store inputs into the array
        sorted[0] = a0;
        sorted[1] = a1;
        sorted[2] = a2;
        sorted[3] = a3;
        sorted[4] = a4;
        sorted[5] = a5;
        sorted[6] = a6;
        sorted[7] = a7;
        sorted[8] = a8;

        // Simple bubble sort
        for (i = 0; i < 9; i = i + 1) begin
            for (j = 0; j < 9 - i - 1; j = j + 1) begin
                if (sorted[j] > sorted[j+1]) begin
                    // Swap elements
                    temp = sorted[j];
                    sorted[j] = sorted[j+1];
                    sorted[j+1] = temp;
                end
            end
        end

        // Return the median, which is the 5th element (index 4)
        median_9 = sorted[4];
    end
endfunction

function [7:0] median_9_ver2(
    input [7:0] a0, a1, a2, a3, a4, a5, a6, a7, a8
);
    begin
    reg [7:0] sorted [8:0];  // Array to store the sorted elements
    reg [7:0] temp;
        // Store inputs into the array
        sorted[0] = a0;
        sorted[1] = a1;
        sorted[2] = a2;
        sorted[3] = a3;
        sorted[4] = a4;
        sorted[5] = a5;
        sorted[6] = a6;
        sorted[7] = a7;
        sorted[8] = a8;

        //first 3 group
        if (sorted[1] > sorted[0]) begin
            temp = sorted[0];
            sorted[0] = sorted[1];
            sorted[1] = temp;
        end
        
        if (sorted[2] > sorted[1]) begin
            temp = sorted[1];
            sorted[1] = sorted[2];
            sorted[2] = temp;
        end

        if (sorted[1] > sorted[0]) begin
            temp = sorted[0];
            sorted[0] = sorted[1];
            sorted[1] = temp;
        end

        // Second 3 group
        if (sorted[4] > sorted[3]) begin
            temp = sorted[3];
            sorted[3] = sorted[4];
            sorted[4] = temp;
        end

        if (sorted[5] > sorted[4]) begin
            temp = sorted[4];
            sorted[4] = sorted[5];
            sorted[5] = temp;
        end

        if (sorted[4] > sorted[3]) begin
            temp = sorted[3];
            sorted[3] = sorted[4];
            sorted[4] = temp;
        end

        // Third 3 group
        if (sorted[7] > sorted[6]) begin
            temp = sorted[6];
            sorted[6] = sorted[7];
            sorted[7] = temp;
        end

        if (sorted[8] > sorted[7]) begin
            temp = sorted[7];
            sorted[7] = sorted[8];
            sorted[8] = temp;
        end

        if (sorted[7] > sorted[6]) begin
            temp = sorted[6];
            sorted[6] = sorted[7];
            sorted[7] = temp;
        end

        // Smallest 3
        if (sorted[3] > sorted[0]) begin
            temp = sorted[0];
            sorted[0] = sorted[3];
            sorted[3] = temp;
        end

        if (sorted[6] > sorted[3]) begin
            temp = sorted[3];
            sorted[3] = sorted[6];
            sorted[6] = temp;
        end

        // Mid 3
        if (sorted[4] > sorted[1]) begin
            temp = sorted[1];
            sorted[1] = sorted[4];
            sorted[4] = temp;
        end

        if (sorted[7] > sorted[4]) begin
            temp = sorted[4];
            sorted[4] = sorted[7];
            sorted[7] = temp;
        end

        if (sorted[4] > sorted[1]) begin
            temp = sorted[1];
            sorted[1] = sorted[4];
            sorted[4] = temp;
        end

        // Big 3
        if (sorted[8] > sorted[5]) begin
            temp = sorted[5];
            sorted[5] = sorted[8];
            sorted[8] = temp;
        end

        if (sorted[5] > sorted[2]) begin
            temp = sorted[2];
            sorted[2] = sorted[5];
            sorted[5] = temp;
        end

        // Final 3 sort
        if (sorted[4] > sorted[2]) begin
            temp = sorted[2];
            sorted[2] = sorted[4];
            sorted[4] = temp;
        end

        if (sorted[6] > sorted[4]) begin
            temp = sorted[4];
            sorted[4] = sorted[6];
            sorted[6] = temp;
        end

        if (sorted[4] > sorted[2]) begin
            temp = sorted[2];
            sorted[2] = sorted[4];
            sorted[4] = temp;
        end

        //sorted[0] = (sorted[1]>sorted[0]) ? sorted[0] : sorted[1];
        //sorted[1] = (sorted[1]>sorted[0]) ? sorted[1] : sorted[0];

        //sorted[1] = (sorted[2]>sorted[1]) ? sorted[1] : sorted[2];
        //sorted[2] = (sorted[2]>sorted[1]) ? sorted[2] : sorted[1];

        //sorted[0] = (sorted[1]>sorted[0]) ? sorted[0] : sorted[1];
        //sorted[1] = (sorted[1]>sorted[0]) ? sorted[1] : sorted[0];
        
        //second 3 group
        //sorted[3] = (sorted[4]>sorted[3]) ? sorted[3] : sorted[4];
        //sorted[4] = (sorted[4]>sorted[3]) ? sorted[4] : sorted[3];

        //sorted[4] = (sorted[5]>sorted[4]) ? sorted[4] : sorted[5];
        //sorted[5] = (sorted[5]>sorted[4]) ? sorted[5] : sorted[4];

        //sorted[3] = (sorted[4]>sorted[3]) ? sorted[3] : sorted[4];
        //sorted[4] = (sorted[4]>sorted[3]) ? sorted[4] : sorted[3];

        ////third 3 group
        //sorted[6] = (sorted[7]>sorted[6]) ? sorted[6] : sorted[7];
        //sorted[7] = (sorted[7]>sorted[6]) ? sorted[7] : sorted[6];

        //sorted[7] = (sorted[8]>sorted[7]) ? sorted[7] : sorted[8];
        //sorted[8] = (sorted[8]>sorted[7]) ? sorted[8] : sorted[7];

        //sorted[6] = (sorted[7]>sorted[6]) ? sorted[6] : sorted[7];
        //sorted[7] = (sorted[7]>sorted[6]) ? sorted[7] : sorted[6];

        ////smallest 3
        //sorted[3] = (sorted[3]>sorted[0]) ? sorted[3] : sorted[0];
        //sorted[6] = (sorted[6]>sorted[3]) ? sorted[6] : sorted[3];

        ////mid 3
        //sorted[1] = (sorted[4]>sorted[1]) ? sorted[1] : sorted[4];
        //sorted[4] = (sorted[4]>sorted[1]) ? sorted[4] : sorted[1];

        //sorted[4] = (sorted[7]>sorted[4]) ? sorted[4] : sorted[7];

        //sorted[4] = (sorted[4]>sorted[1]) ? sorted[4] : sorted[1];

        ////big 3
        //sorted[5] = (sorted[8]>sorted[5]) ? sorted[5] : sorted[8];

        //sorted[2] = (sorted[5]>sorted[2]) ? sorted[2] : sorted[5];

        ////final 3 sort
        //sorted[2] = (sorted[4]>sorted[2]) ? sorted[2] : sorted[4];
        //sorted[4] = (sorted[4]>sorted[2]) ? sorted[4] : sorted[2];

        //sorted[4] = (sorted[6]>sorted[4]) ? sorted[4] : sorted[6];

        //sorted[4] = (sorted[4]>sorted[2]) ? sorted[4] : sorted[2];

        // Return the median, which is the 5th element (index 4)
        median_9_ver2 = sorted[4];
    end
endfunction


endmodule

module Median_filter_p1(
    a0, a1, a2, a3, a4, a5, a6, a7, a8,
    o1, o2, o4, o5, o6, o7, o8
);
input [7:0] a0, a1, a2, a3, a4, a5, a6, a7, a8;
output reg [7:0] o1, o2, o4, o5, o6, o7, o8;

reg [7:0] sorted [8:0];  // Array to store the sorted elements
reg [7:0] temp;

always @(*) begin
    // Store inputs into the array
    sorted[0] = a0;
    sorted[1] = a1;
    sorted[2] = a2;
    sorted[3] = a3;
    sorted[4] = a4;
    sorted[5] = a5;
    sorted[6] = a6;
    sorted[7] = a7;
    sorted[8] = a8;

    //first 3 group
    if (sorted[1] > sorted[0]) begin
        temp = sorted[0];
        sorted[0] = sorted[1];
        sorted[1] = temp;
    end
    
    if (sorted[2] > sorted[1]) begin
        temp = sorted[1];
        sorted[1] = sorted[2];
        sorted[2] = temp;
    end

    if (sorted[1] > sorted[0]) begin
        temp = sorted[0];
        sorted[0] = sorted[1];
        sorted[1] = temp;
    end

    // Second 3 group
    if (sorted[4] > sorted[3]) begin
        temp = sorted[3];
        sorted[3] = sorted[4];
        sorted[4] = temp;
    end

    if (sorted[5] > sorted[4]) begin
        temp = sorted[4];
        sorted[4] = sorted[5];
        sorted[5] = temp;
    end

    if (sorted[4] > sorted[3]) begin
        temp = sorted[3];
        sorted[3] = sorted[4];
        sorted[4] = temp;
    end

    // Third 3 group
    if (sorted[7] > sorted[6]) begin
        temp = sorted[6];
        sorted[6] = sorted[7];
        sorted[7] = temp;
    end

    if (sorted[8] > sorted[7]) begin
        temp = sorted[7];
        sorted[7] = sorted[8];
        sorted[8] = temp;
    end

    if (sorted[7] > sorted[6]) begin
        temp = sorted[6];
        sorted[6] = sorted[7];
        sorted[7] = temp;
    end

    // Smallest 3
    if (sorted[3] > sorted[0]) begin
        temp = sorted[0];
        sorted[0] = sorted[3];
        sorted[3] = temp;
    end

    if (sorted[6] > sorted[3]) begin
        temp = sorted[3];
        sorted[3] = sorted[6];
        sorted[6] = temp;
    end

    // Mid 3
    if (sorted[4] > sorted[1]) begin
        temp = sorted[1];
        sorted[1] = sorted[4];
        sorted[4] = temp;
    end

    o1 = sorted[1];
    o2 = sorted[2];
    o4 = sorted[4];
    o5 = sorted[5];
    o6 = sorted[6];
    o7 = sorted[7];
    o8 = sorted[8];
end

endmodule

module Median_filter_p2(
    a1, a2, a4, a5, a6, a7, a8,
    o4
);

input [7:0] a1, a2, a4, a5, a6, a7, a8;
output reg [7:0] o4;

reg [7:0] sorted [8:0];  // Array to store the sorted elements
reg [7:0] temp;

always @(*) begin

    sorted[1] = a1;
    sorted[2] = a2;
    sorted[4] = a4;
    sorted[5] = a5;
    sorted[6] = a6;
    sorted[7] = a7;
    sorted[8] = a8;

    if (sorted[7] > sorted[4]) begin
        temp = sorted[4];
        sorted[4] = sorted[7];
        sorted[7] = temp;
    end

    if (sorted[4] > sorted[1]) begin
        temp = sorted[1];
        sorted[1] = sorted[4];
        sorted[4] = temp;
    end

    // Big 3
    if (sorted[8] > sorted[5]) begin
        temp = sorted[5];
        sorted[5] = sorted[8];
        sorted[8] = temp;
    end

    if (sorted[5] > sorted[2]) begin
        temp = sorted[2];
        sorted[2] = sorted[5];
        sorted[5] = temp;
    end

    // Final 3 sort
    if (sorted[4] > sorted[2]) begin
        temp = sorted[2];
        sorted[2] = sorted[4];
        sorted[4] = temp;
    end

    if (sorted[6] > sorted[4]) begin
        temp = sorted[4];
        sorted[4] = sorted[6];
        sorted[6] = temp;
    end

    if (sorted[4] > sorted[2]) begin
        temp = sorted[2];
        sorted[2] = sorted[4];
        sorted[4] = temp;
    end

    o4 = sorted[4];
end

endmodule