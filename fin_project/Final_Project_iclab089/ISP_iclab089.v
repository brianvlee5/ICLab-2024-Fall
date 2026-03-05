module ISP(
    // Input Signals
    input clk,
    input rst_n,
    input in_valid,
    input [3:0] in_pic_no,
    input [1:0] in_mode,
    input [1:0] in_ratio_mode,

    // Output Signals
    output out_valid,
    output [7:0] out_data,
    
    // DRAM Signals
    // axi write address channel
    // src master
    output [3:0]  awid_s_inf,
    output [31:0] awaddr_s_inf,
    output [2:0]  awsize_s_inf,
    output [1:0]  awburst_s_inf,
    output [7:0]  awlen_s_inf,
    output        awvalid_s_inf,
    // src slave
    input         awready_s_inf,
    // -----------------------------
  
    // axi write data channel 
    // src master
    output [127:0] wdata_s_inf,
    output         wlast_s_inf,
    output         wvalid_s_inf,
    // src slave
    input          wready_s_inf,
  
    // axi write response channel 
    // src slave
    input [3:0]    bid_s_inf,
    input [1:0]    bresp_s_inf,
    input          bvalid_s_inf,
    // src master 
    output         bready_s_inf,
    // -----------------------------
  
    // axi read address channel 
    // src master
    output [3:0]   arid_s_inf,
    output [31:0]  araddr_s_inf,
    output [7:0]   arlen_s_inf,
    output [2:0]   arsize_s_inf,
    output [1:0]   arburst_s_inf,
    output         arvalid_s_inf,
    // src slave
    input          arready_s_inf,
    // -----------------------------
  
    // axi read data channel 
    // slave
    input [3:0]    rid_s_inf,
    input [127:0]  rdata_s_inf,
    input [1:0]    rresp_s_inf,
    input          rlast_s_inf,
    input          rvalid_s_inf,
    // master
    output         rready_s_inf
    
);

// Your Design
//===============================================================
//                  Parameters and regs
//===============================================================
parameter IDLE = 3'd0;
parameter EXPO_WAIT_READY = 3'd1;
parameter EXPO_READ_AND_WRITE = 3'd2;
parameter EXPO_OUTPUT = 3'd3;
parameter EXPO_READ_AND_WAIT = 3'd4;
parameter EXPO_WRITE = 3'd5;
parameter STEAL_OR_NOT = 3'd6;
parameter STEAL_OUTPUT = 3'd7;


reg [2:0] current_state, next_state;
reg [3:0] in_pic_no_reg;
reg [1:0] in_ratio_mode_reg;

reg [7:0] cntr;
reg [7:0] pix_reg [0:31];
reg [15:0] contrast_reg [0:2];
reg [15:0] contrast_reg_2 [0:2];

reg [7:0] sub_abs_8b_ina [0:5];
reg [7:0] sub_abs_8b_inb [0:5];
reg [8:0] sub_abs_8b_out [0:5];

reg [8:0] add_9b_ina [0:5];
reg [8:0] add_9b_inb [0:5];
reg [9:0] add_9b_out [0:5];

reg [9:0] add_10b_ina [0:1];
reg [9:0] add_10b_inb [0:1];
reg [10:0] add_10b_out [0:1];

reg [10:0] add_11b_ina [0:1];
reg [10:0] add_11b_inb [0:1];
reg [11:0] add_11b_out [0:1];

reg [15:0] div_ina;
reg [5:0] div_inb;
reg [10:0] div_out;

wire [127:0] expo_shifted_data;

wire [10:0] out_sum_wire;
wire [15:0] contrast_res_wire [0:2];

wire [7:0] cmp_res;

reg [7:0] exp_res_store [0:15];
reg [7:0] minmax_res_store [0:15];
reg [1:0] focus_res_store [0:15];
reg exp_store_flag [0:15];
reg all_zero_flag [0:15];
reg [7:0] focus_pix_reg [0:5][0:5];
reg [1:0] in_mode_reg;

reg [9:0] add_9b_out_reg [0:2];
reg [8:0] sub_abs_8b_out_reg [0:5];

reg [6:0] exp_add_ina [0:1]; 
reg [6:0] exp_add_inb [0:1]; 
reg [6:0] exp_add_inc [0:1]; 
reg [6:0] exp_add_ind [0:1]; 
reg [6:0] exp_add_ine [0:1]; 
reg [6:0] exp_add_inf [0:1]; 
reg [6:0] exp_add_ing [0:1]; 
reg [6:0] exp_add_inh [0:1]; 
reg [8:0] exp_add_outa [0:1]; 
reg [8:0] exp_add_outb [0:1];

reg [8:0] exp_add_store_reg [0:3];

reg [8:0] exp_add2_ina; 
reg [8:0] exp_add2_inb; 
reg [8:0] exp_add2_inc; 
reg [8:0] exp_add2_ind; 
reg [17:0] exp_add2_in_exp; 
reg [17:0] exp_add2_out; 
//===============================================================
//                  State
//===============================================================

//current state
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        current_state <= IDLE;
    else
        current_state <= next_state;
end

//next state
always @(*) begin
    case(current_state) 
        IDLE: begin
            if(in_valid) begin
                next_state = STEAL_OR_NOT;
            end
            else
                next_state = IDLE;
        end
        STEAL_OR_NOT: begin
            if(all_zero_flag[in_pic_no_reg])
                next_state = STEAL_OUTPUT;
            else if(exp_store_flag[in_pic_no_reg] && in_ratio_mode_reg == 2) 
                next_state = STEAL_OUTPUT;
            else begin
                next_state = EXPO_WAIT_READY;
            end
        end
        EXPO_WAIT_READY: begin
            if(!arready_s_inf)
                next_state = EXPO_WAIT_READY;
            else
                next_state = EXPO_READ_AND_WAIT;
        end
        EXPO_READ_AND_WAIT: begin
            if(cntr == 1)
                next_state = EXPO_READ_AND_WRITE;
            else
                next_state = EXPO_READ_AND_WAIT;
        end
        EXPO_READ_AND_WRITE: begin
            if(cntr == 189)
                next_state = EXPO_WRITE;
            else
                next_state = EXPO_READ_AND_WRITE;
        end
        EXPO_WRITE: begin
            if(cntr == 191)
                next_state = EXPO_OUTPUT;
            else
                next_state = EXPO_WRITE;
        end
        EXPO_OUTPUT: begin
            if(cntr == 3)
                next_state = IDLE;
            else
                next_state = EXPO_OUTPUT;
        end
        default: next_state = IDLE;
    endcase
end

//cntr
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        cntr <= 0;
    else begin
        case(current_state)
            EXPO_READ_AND_WAIT: begin
                if(rvalid_s_inf) begin
                    if(cntr > 0)
                        cntr <= 0;
                    else
                        cntr <= cntr + 1;
                end
                else
                    cntr <= cntr;
            end
            EXPO_READ_AND_WRITE: begin
                if(rvalid_s_inf && wready_s_inf) begin
                    if(cntr > 190)
                        cntr <= 0;
                    else
                        cntr <= cntr + 1;
                end
                else
                    cntr <= cntr;
            end
            EXPO_WRITE: begin
                if(wvalid_s_inf) begin
                    if(cntr > 190)
                        cntr <= 0;
                    else
                        cntr <= cntr + 1;
                end
                else
                    cntr <= cntr;
            end
            EXPO_OUTPUT: begin
                cntr <= cntr + 1;
            end
            default: cntr <= 8'b0;
        endcase
    end
end

//===============================================================
//                      Design
//===============================================================
reg [17:0] expo_res_reg;
reg [23:0] greyed_pixel;

//pic no reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        in_pic_no_reg <= 0;
    else begin
        if(in_valid && current_state == IDLE)
            in_pic_no_reg <= in_pic_no;
        else
            in_pic_no_reg <= in_pic_no_reg;
    end
end

//in mode reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        in_mode_reg <= 0;
    else begin
        if(in_valid && current_state == IDLE)
            in_mode_reg <= in_mode;
        else
            in_mode_reg <= in_mode_reg;
    end
end

//ratio mode reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        in_ratio_mode_reg <= 0;
    else begin
        if(in_valid && current_state == IDLE) begin
            if(in_mode == 1)
                in_ratio_mode_reg <= in_ratio_mode;
            else
                in_ratio_mode_reg <= 2;
        end
        else 
            in_ratio_mode_reg <= in_ratio_mode_reg;
    end
end

//pix reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer i=0; i<32; i+=1) begin
            pix_reg[i] <= 0;
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                for(integer i=0; i<32; i+=1) begin
                    pix_reg[i] <= 0;
                end
            end
            EXPO_READ_AND_WAIT: begin
                if(rvalid_s_inf) begin
                    pix_reg[0] <= expo_shifted_data[127:120];
                    pix_reg[1] <= expo_shifted_data[119:112];
                    pix_reg[2] <= expo_shifted_data[111:104];
                    pix_reg[3] <= expo_shifted_data[103:96];
                    pix_reg[4] <= expo_shifted_data[95:88];
                    pix_reg[5] <= expo_shifted_data[87:80];
            
                    pix_reg[6] <= expo_shifted_data[79:72];
                    pix_reg[7] <= expo_shifted_data[71:64];
                    pix_reg[8] <= expo_shifted_data[63:56];
                    pix_reg[9] <= expo_shifted_data[55:48];
                    pix_reg[10] <= expo_shifted_data[47:40];
                    pix_reg[11] <= expo_shifted_data[39:32];
            
                    pix_reg[12] <= expo_shifted_data[31:24];
                    pix_reg[13] <= expo_shifted_data[23:16];
                    pix_reg[14] <= expo_shifted_data[15:8];
                    pix_reg[15] <= expo_shifted_data[7:0];

                    pix_reg[16] <= pix_reg[0];
                    pix_reg[17] <= pix_reg[1];
                    pix_reg[18] <= pix_reg[2];
                    pix_reg[19] <= pix_reg[3];
                    pix_reg[20] <= pix_reg[4];
                    pix_reg[21] <= pix_reg[5];

                    pix_reg[22] <= pix_reg[6];
                    pix_reg[23] <= pix_reg[7];
                    pix_reg[24] <= pix_reg[8];
                    pix_reg[25] <= pix_reg[9];
                    pix_reg[26] <= pix_reg[10];
                    pix_reg[27] <= pix_reg[11];

                    pix_reg[28] <= pix_reg[12];
                    pix_reg[29] <= pix_reg[13];
                    pix_reg[30] <= pix_reg[14];
                    pix_reg[31] <= pix_reg[15];
                end
                else begin
                    for(integer i=0; i<32; i+=1) begin
                        pix_reg[i] <= pix_reg[i];
                    end
                end
            end
            EXPO_READ_AND_WRITE: begin
                if(rvalid_s_inf && wready_s_inf) begin
                    pix_reg[0] <= expo_shifted_data[127:120];
                    pix_reg[1] <= expo_shifted_data[119:112];
                    pix_reg[2] <= expo_shifted_data[111:104];
                    pix_reg[3] <= expo_shifted_data[103:96];
                    pix_reg[4] <= expo_shifted_data[95:88];
                    pix_reg[5] <= expo_shifted_data[87:80];
            
                    pix_reg[6] <= expo_shifted_data[79:72];
                    pix_reg[7] <= expo_shifted_data[71:64];
                    pix_reg[8] <= expo_shifted_data[63:56];
                    pix_reg[9] <= expo_shifted_data[55:48];
                    pix_reg[10] <= expo_shifted_data[47:40];
                    pix_reg[11] <= expo_shifted_data[39:32];
            
                    pix_reg[12] <= expo_shifted_data[31:24];
                    pix_reg[13] <= expo_shifted_data[23:16];
                    pix_reg[14] <= expo_shifted_data[15:8];
                    pix_reg[15] <= expo_shifted_data[7:0];

                    pix_reg[16] <= pix_reg[0];
                    pix_reg[17] <= pix_reg[1];
                    pix_reg[18] <= pix_reg[2];
                    pix_reg[19] <= pix_reg[3];
                    pix_reg[20] <= pix_reg[4];
                    pix_reg[21] <= pix_reg[5];

                    pix_reg[22] <= pix_reg[6];
                    pix_reg[23] <= pix_reg[7];
                    pix_reg[24] <= pix_reg[8];
                    pix_reg[25] <= pix_reg[9];
                    pix_reg[26] <= pix_reg[10];
                    pix_reg[27] <= pix_reg[11];

                    pix_reg[28] <= pix_reg[12];
                    pix_reg[29] <= pix_reg[13];
                    pix_reg[30] <= pix_reg[14];
                    pix_reg[31] <= pix_reg[15];
                end
                else begin
                    for(integer i=0; i<32; i+=1) begin
                        pix_reg[i] <= pix_reg[i];
                    end
                end
            end
            EXPO_WRITE: begin
                if(wready_s_inf) begin
                    pix_reg[0] <= expo_shifted_data[127:120];
                    pix_reg[1] <= expo_shifted_data[119:112];
                    pix_reg[2] <= expo_shifted_data[111:104];
                    pix_reg[3] <= expo_shifted_data[103:96];
                    pix_reg[4] <= expo_shifted_data[95:88];
                    pix_reg[5] <= expo_shifted_data[87:80];
            
                    pix_reg[6] <= expo_shifted_data[79:72];
                    pix_reg[7] <= expo_shifted_data[71:64];
                    pix_reg[8] <= expo_shifted_data[63:56];
                    pix_reg[9] <= expo_shifted_data[55:48];
                    pix_reg[10] <= expo_shifted_data[47:40];
                    pix_reg[11] <= expo_shifted_data[39:32];
            
                    pix_reg[12] <= expo_shifted_data[31:24];
                    pix_reg[13] <= expo_shifted_data[23:16];
                    pix_reg[14] <= expo_shifted_data[15:8];
                    pix_reg[15] <= expo_shifted_data[7:0];

                    pix_reg[16] <= pix_reg[0];
                    pix_reg[17] <= pix_reg[1];
                    pix_reg[18] <= pix_reg[2];
                    pix_reg[19] <= pix_reg[3];
                    pix_reg[20] <= pix_reg[4];
                    pix_reg[21] <= pix_reg[5];

                    pix_reg[22] <= pix_reg[6];
                    pix_reg[23] <= pix_reg[7];
                    pix_reg[24] <= pix_reg[8];
                    pix_reg[25] <= pix_reg[9];
                    pix_reg[26] <= pix_reg[10];
                    pix_reg[27] <= pix_reg[11];

                    pix_reg[28] <= pix_reg[12];
                    pix_reg[29] <= pix_reg[13];
                    pix_reg[30] <= pix_reg[14];
                    pix_reg[31] <= pix_reg[15];
                end
                else begin
                    for(integer i=0; i<32; i+=1) begin
                        pix_reg[i] <= pix_reg[i];
                    end
                end
            end
            default: begin
                for(integer i=0; i<32; i+=1) begin
                    pix_reg[i] <= pix_reg[i];
                end
            end
        endcase
    end
end

//for expo res reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        expo_res_reg <= 0;
    else begin
        case(current_state)
            IDLE: begin
                expo_res_reg <= 0;
            end
            EXPO_READ_AND_WRITE: begin
                if(wready_s_inf && rvalid_s_inf) begin
                    expo_res_reg <= exp_add2_out;
                end
                else
                    expo_res_reg <= expo_res_reg;
            end
            EXPO_WRITE: begin
                if(wready_s_inf) begin
                    expo_res_reg <= exp_add2_out;
                end
                else
                    expo_res_reg <= expo_res_reg;
            end
            EXPO_OUTPUT: begin
                if(cntr == 0)
                    expo_res_reg <= exp_add2_out;
                else
                    expo_res_reg <= expo_res_reg;
            end
            default: begin
                expo_res_reg <= expo_res_reg;
            end
        endcase
    end
end

//for sending gray scaled pixel to pix reg
always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin
        if(cntr >= 90 && cntr <= 101) begin
            if(cntr % 2 == 0)//even
                greyed_pixel = {wdata_s_inf[111:104] >> 1, wdata_s_inf[119:112] >> 1, wdata_s_inf[127:120] >> 1};
            else
                greyed_pixel = {wdata_s_inf[7:0] >> 1, wdata_s_inf[15:8] >> 1, wdata_s_inf[23:16] >> 1};
        end
        else begin
            if(cntr % 2 == 0)//even
                greyed_pixel = {wdata_s_inf[111:104] >> 2, wdata_s_inf[119:112] >> 2, wdata_s_inf[127:120] >> 2};
            else
                greyed_pixel = {wdata_s_inf[7:0] >> 2, wdata_s_inf[15:8] >> 2, wdata_s_inf[23:16] >> 2};
        end
    end
    else
        greyed_pixel = 0;
end

//storing contrast
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<3; i+=1) begin
            contrast_reg[i] <= 0;
        end
    end
    else begin
        case(cntr)
            5: begin
                for(integer i=0; i<3; i+=1) begin
                    contrast_reg[i] <= 0;
                end
            end
            168: begin
                contrast_reg[2] <= contrast_res_wire[2];
            end
            169: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
            end
            170: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
                contrast_reg[0] <= contrast_res_wire[0];
            end
            171: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
            end
            172: begin
                contrast_reg[2] <= contrast_res_wire[2];
            end
            173: begin
                contrast_reg[2] <= contrast_res_wire[2];
            end
            174: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
            end
            175: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
                contrast_reg[0] <= contrast_res_wire[0];
            end
            176: begin
                contrast_reg[2] <= contrast_res_wire[2];
                contrast_reg[1] <= contrast_res_wire[1];
            end
            177: begin
                contrast_reg[2] <= contrast_res_wire[2];
            end
            178: begin
                contrast_reg[0] <= contrast_reg[0] >> 2;
                contrast_reg[1] <= contrast_reg[1] >> 4;
                contrast_reg[2] <= div_out;
            end
            default: begin
                for(integer i=0; i<3; i+=1) begin
                    contrast_reg[i] <= contrast_reg[i];
                end
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<3; i+=1) begin
            contrast_reg_2[i] <= contrast_reg_2[i];
        end
    end
    else begin
        if(current_state == EXPO_READ_AND_WRITE)
            for(integer i=0; i<3; i+=1) contrast_reg_2[i] <= contrast_reg[i];
        else
            for(integer i=0; i<3; i+=1) contrast_reg_2[i] <= contrast_reg_2[i];
    end
end

//===============================================================
//                         AXI4
//===============================================================
reg [31:0] araddr;
reg arvalid;
reg [7:0] arlen;

reg rready;
wire [7:0] test [0:15];

reg [31:0] awaddr;
reg awvalid;
reg [7:0]awlen;
reg wvalid;

//read addr channel
assign arid_s_inf = 4'b0000;
assign araddr_s_inf = araddr;
assign arlen_s_inf = arlen;
assign arsize_s_inf = (!rst_n) ? 0 : 3'b100;
assign arburst_s_inf = (!rst_n) ? 0 : 2'b01;
assign arvalid_s_inf = (current_state == EXPO_WAIT_READY) ? 1 : 0;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        araddr <= 0;
    else begin
        if(current_state == IDLE && in_valid) begin
            araddr <= 32'h10000 + 3072 * in_pic_no;  
        end
        else
            araddr <= araddr;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        arlen <= 0;
    else begin
        if(current_state == IDLE && in_valid) begin
            arlen <= 191;
        end
        else
            arlen <= arlen;
    end
end

//read data channel
assign rready_s_inf = rready;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        rready <= 0;
    else begin
        case(current_state)
            EXPO_READ_AND_WAIT: begin
                rready <= 1;
            end
            EXPO_READ_AND_WRITE: begin
                if(!wready_s_inf)
                    rready <= 0;
                else
                    rready <= 1;
            end
            default: rready <= 0;
        endcase
    end
end


//write addr channel

assign awid_s_inf = (!rst_n) ? 0 : 4'b1111;
assign awburst_s_inf = (!rst_n) ? 0 : 2'b01;
assign awsize_s_inf = (!rst_n) ? 0 : 3'b100;
assign awlen_s_inf = (!rst_n) ? 0 : 8'd191;
assign awaddr_s_inf = awaddr;
assign awvalid_s_inf = awvalid;
assign bready_s_inf = (!rst_n) ? 0 : 1'b1;

//awaddr
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        awaddr <= 0;
    else if(current_state == IDLE && in_valid)
        awaddr <= 32'h10000 + 3072 * in_pic_no;  
    else
        awaddr <= awaddr;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        awvalid <= 0;
    else begin
        if(current_state == EXPO_READ_AND_WAIT && (rvalid_s_inf && (cntr == 0 || cntr == 1)))//awvalid only up for last two cycles of read & wait
            awvalid <= 1;
        else
            awvalid <= 0;
    end
end

//write data channel
reg wlast;

assign wvalid_s_inf = wvalid;
assign wdata_s_inf = (!rst_n) ? 0 : {pix_reg[16], pix_reg[17], pix_reg[18], pix_reg[19], pix_reg[20], pix_reg[21],
                      pix_reg[22], pix_reg[23], pix_reg[24], pix_reg[25], pix_reg[26], pix_reg[27],
                      pix_reg[28], pix_reg[29], pix_reg[30], pix_reg[31]};
assign wlast_s_inf = wlast;

always @(*) begin
    if(current_state == EXPO_WRITE && cntr == 191) begin 
        wlast = 1;
    end
    else
        wlast = 0;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        wvalid <= 0;
    else begin
        if(current_state == EXPO_READ_AND_WRITE) begin
            if(!rvalid_s_inf)
                wvalid <= 0;
            else
                wvalid <= 1;
        end
        else if(current_state == EXPO_WRITE) 
            wvalid <= 1;
        else
            wvalid <= 0;
    end
end

//===============================================================
//                      Max Min
//===============================================================
reg [7:0] stage_reg [0:7];
reg [7:0] stage_comp [0:7];
reg [7:0] r_max, g_max, b_max, r_min, g_min, b_min;
reg [7:0] max_temp, min_temp;
reg [9:0] max_sum, min_sum;

//stage between 16 maxmin
always @(posedge clk) begin
    if(current_state == EXPO_READ_AND_WAIT || current_state == EXPO_READ_AND_WRITE || current_state == EXPO_WRITE) begin 
        for(int i=0; i<8; i+=1) stage_reg[i] <= stage_comp[i];
    end
    else begin
        for(int i=0; i<8; i+=1) stage_reg[i] <= stage_reg[i];
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        r_max <= 0; 
        g_max <= 0; 
        b_max <= 0; 
        r_min <= 8'b11111111;
        g_min <= 8'b11111111;
        b_min <= 8'b11111111;
    end
    else begin
        case(current_state)
            EXPO_READ_AND_WRITE, EXPO_WRITE: begin
                if(cntr <= 63) begin
                    r_max <= (max_temp > r_max) ? max_temp : r_max;
                    r_min <= (min_temp < r_min) ? min_temp : r_min;
                end
                else if(cntr > 63 && cntr <= 127) begin
                    g_max <= (max_temp > g_max) ? max_temp : g_max;
                    g_min <= (min_temp < g_min) ? min_temp : g_min;
                end
                else begin
                    b_max <= (max_temp > b_max) ? max_temp : b_max;
                    b_min <= (min_temp < b_min) ? min_temp : b_min;
                end
            end
            default: begin
                r_max <= 0; 
                g_max <= 0; 
                b_max <= 0; 
                r_min <= 8'b11111111;
                g_min <= 8'b11111111;
                b_min <= 8'b11111111;
            end
        endcase
    end
end

always @(posedge clk) begin
    if(current_state == EXPO_OUTPUT) begin 
        case(cntr)
            0: begin
                max_sum <= (r_max + g_max + b_max);
                min_sum <= (r_min + g_min + b_min);
            end
            1: begin
                max_sum <= max_sum/3;
                min_sum <= min_sum/3;
            end
            default: begin
                max_sum <= max_sum;
                min_sum <= min_sum;
            end
        endcase
    end
    else begin
        max_sum <= max_sum;
        min_sum <= min_sum;
    end
end


//===============================================================
//                  Output
//===============================================================
reg out_valid_wire;
reg [7:0] out_data_wire;

assign out_valid = (!rst_n) ? 0 : out_valid_wire;
assign out_data = (!rst_n) ? 0 : out_data_wire;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        out_valid_wire <= 0;
        out_data_wire <= 0;
    end
    else begin
        case(current_state)
            EXPO_OUTPUT: begin
                if(cntr == 3) begin
                    out_valid_wire <= 1;
                    case(in_mode_reg)
                        0: out_data_wire <= focus_res_store[in_pic_no_reg];
                        1: out_data_wire <= expo_res_reg >> 10;
                        2: out_data_wire <= (max_sum + min_sum) >> 1;
                        default: out_data_wire <= 0;
                    endcase
                end
                else begin
                    out_valid_wire <= 0;
                    out_data_wire <= 0;
                end
            end
            STEAL_OUTPUT: begin
                out_valid_wire <= 1;
                if(all_zero_flag[in_pic_no_reg])
                    out_data_wire <= 0;
                else if(in_mode_reg == 0)
                    out_data_wire <= focus_res_store[in_pic_no_reg];
                else if(in_mode_reg == 1)
                    out_data_wire <= exp_res_store[in_pic_no_reg];
                else
                    out_data_wire <= minmax_res_store[in_pic_no_reg];
            end
            default: begin
                out_valid_wire <= 0;
                out_data_wire <= 0;
            end
        endcase
    end
end

//===============================================================
//                   Storing result
//===============================================================
//exp res store
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        for(integer i=0; i<16; i+=1) exp_res_store[i] <= 0;
    else begin
        case(current_state)
            EXPO_OUTPUT: begin
                exp_res_store[in_pic_no_reg] <= expo_res_reg >> 10;
            end
            default: begin
                for(integer i=0; i<16; i+=1) exp_res_store[i] <= exp_res_store[i];
            end
        endcase
    end
end

//exp store flag
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        for(integer i=0; i<16; i+=1) exp_store_flag[i] <= 0;
    else begin
        case(current_state)
            EXPO_OUTPUT: begin
                if(exp_store_flag[in_pic_no_reg] == 0)
                    exp_store_flag[in_pic_no_reg] <= 1;
                else
                    exp_store_flag[in_pic_no_reg] <= exp_store_flag[in_pic_no_reg];
            end
            default: begin
                for(integer i=0; i<16; i+=1) exp_store_flag[i] <= exp_store_flag[i];
            end
        endcase
    end
end

//zeros
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        for(integer i=0; i<16; i+=1) all_zero_flag[i] <= 0;
    else begin
        if(current_state == EXPO_READ_AND_WRITE || current_state == EXPO_WRITE) begin
            if(wdata_s_inf == 32'b0)
                all_zero_flag[in_pic_no_reg] <= 1;
            else
                all_zero_flag[in_pic_no_reg] <= 0;
        end
        else
            for(integer i=0; i<16; i+=1) all_zero_flag[i] <= all_zero_flag[i];
    end
end

//store focus when expo
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<6; i+=1) begin
            for(integer j=0; j<6; j+=1) begin
                focus_pix_reg[i][j] <= 0;
            end
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                for(integer i=0; i<6; i+=1) begin
                    for(integer j=0; j<6; j+=1) begin
                        focus_pix_reg[i][j] <= 0;
                    end
                end
            end
            EXPO_READ_AND_WRITE: begin
                case(cntr)
                    26, 90, 154: begin
                        focus_pix_reg[0][0] <= add_9b_out[3]; 
                        focus_pix_reg[0][1] <= add_9b_out[4]; 
                        focus_pix_reg[0][2] <= add_9b_out[5]; 
                    end
                    27, 91, 155: begin
                        focus_pix_reg[0][3] <= add_9b_out[3]; 
                        focus_pix_reg[0][4] <= add_9b_out[4]; 
                        focus_pix_reg[0][5] <= add_9b_out[5]; 
                    end
                    28, 92, 156: begin
                        focus_pix_reg[1][0] <= add_9b_out[3]; 
                        focus_pix_reg[1][1] <= add_9b_out[4]; 
                        focus_pix_reg[1][2] <= add_9b_out[5]; 
                    end
                    29, 93, 157: begin
                        focus_pix_reg[1][3] <= add_9b_out[3]; 
                        focus_pix_reg[1][4] <= add_9b_out[4]; 
                        focus_pix_reg[1][5] <= add_9b_out[5]; 
                    end
                    30, 94, 158: begin
                        focus_pix_reg[2][0] <= add_9b_out[3]; 
                        focus_pix_reg[2][1] <= add_9b_out[4]; 
                        focus_pix_reg[2][2] <= add_9b_out[5]; 
                    end
                    31, 95, 159: begin
                        focus_pix_reg[2][3] <= add_9b_out[3]; 
                        focus_pix_reg[2][4] <= add_9b_out[4]; 
                        focus_pix_reg[2][5] <= add_9b_out[5]; 
                    end
                    32, 96, 160: begin
                        focus_pix_reg[3][0] <= add_9b_out[3]; 
                        focus_pix_reg[3][1] <= add_9b_out[4]; 
                        focus_pix_reg[3][2] <= add_9b_out[5]; 
                    end
                    33, 97, 161: begin
                        focus_pix_reg[3][3] <= add_9b_out[3]; 
                        focus_pix_reg[3][4] <= add_9b_out[4]; 
                        focus_pix_reg[3][5] <= add_9b_out[5]; 
                    end
                    34, 98, 162: begin
                        focus_pix_reg[4][0] <= add_9b_out[3]; 
                        focus_pix_reg[4][1] <= add_9b_out[4]; 
                        focus_pix_reg[4][2] <= add_9b_out[5]; 
                    end
                    35, 99, 163: begin
                        focus_pix_reg[4][3] <= add_9b_out[3]; 
                        focus_pix_reg[4][4] <= add_9b_out[4]; 
                        focus_pix_reg[4][5] <= add_9b_out[5]; 
                    end
                    36, 100, 164: begin
                        focus_pix_reg[5][0] <= add_9b_out[3]; 
                        focus_pix_reg[5][1] <= add_9b_out[4]; 
                        focus_pix_reg[5][2] <= add_9b_out[5]; 
                    end
                    37, 101, 165: begin
                        focus_pix_reg[5][3] <= add_9b_out[3]; 
                        focus_pix_reg[5][4] <= add_9b_out[4]; 
                        focus_pix_reg[5][5] <= add_9b_out[5]; 
                    end
                    default: begin
                        for(integer i=0; i<6; i+=1) begin
                            for(integer j=0; j<6; j+=1) begin
                                focus_pix_reg[i][j] <= focus_pix_reg[i][j];
                            end
                        end
                    end
                endcase
            end
            default: begin
                for(integer i=0; i<6; i+=1) begin
                    for(integer j=0; j<6; j+=1) begin
                        focus_pix_reg[i][j] <= focus_pix_reg[i][j];
                    end
                end
            end
        endcase
    end
end

//store focus res
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer i=0; i<16; i+=1) focus_res_store[i] <= 0;
    end
    else begin
        if(current_state == EXPO_READ_AND_WRITE) begin
            focus_res_store[in_pic_no_reg] <= cmp_res[1:0];
        end
        else
            for(integer i=0; i<16; i+=1) focus_res_store[i] <= focus_res_store[i];
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)  
        for(integer i=0; i<3; i+=1) add_9b_out_reg[i] <= 0;
    else begin
        if(current_state == EXPO_READ_AND_WRITE)
            for(integer i=0; i<3; i+=1) add_9b_out_reg[i] <= add_9b_out[i];
        else
            for(integer i=0; i<3; i+=1) add_9b_out_reg[i] <= add_9b_out_reg[i];
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)  
        for(integer i=0; i<6; i+=1) sub_abs_8b_out_reg[i] <= 0;
    else begin
        for(integer i=0; i<6; i+=1) sub_abs_8b_out_reg[i] <= sub_abs_8b_out[i];
    end
end

//store min max result
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        for(integer i=0; i<16; i+=1) minmax_res_store[i] <= 0;
    else begin
        if(current_state == EXPO_OUTPUT && cntr == 2)
            minmax_res_store[in_pic_no_reg] <= (min_sum + max_sum) >> 1;
        else
            for(integer i=0; i<16; i+=1) minmax_res_store[i] <= minmax_res_store[i];
    end
end

//===============================================================
//                   Modules
//===============================================================

//for sub ina
always @(*) begin
    case(cntr)
        166: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][0];
            sub_abs_8b_ina[1] = focus_pix_reg[0][1];
            sub_abs_8b_ina[2] = focus_pix_reg[0][2];
            sub_abs_8b_ina[3] = focus_pix_reg[0][3];
            sub_abs_8b_ina[4] = focus_pix_reg[0][4];
            sub_abs_8b_ina[5] = focus_pix_reg[0][5];
        end
        167: begin
            sub_abs_8b_ina[0] = focus_pix_reg[1][0];
            sub_abs_8b_ina[1] = focus_pix_reg[1][1];
            sub_abs_8b_ina[2] = focus_pix_reg[1][2];
            sub_abs_8b_ina[3] = focus_pix_reg[1][3];
            sub_abs_8b_ina[4] = focus_pix_reg[1][4];
            sub_abs_8b_ina[5] = focus_pix_reg[1][5];
        end
        168: begin
            sub_abs_8b_ina[0] = focus_pix_reg[2][0];
            sub_abs_8b_ina[1] = focus_pix_reg[2][1];
            sub_abs_8b_ina[2] = focus_pix_reg[2][2];
            sub_abs_8b_ina[3] = focus_pix_reg[2][3];
            sub_abs_8b_ina[4] = focus_pix_reg[2][4];
            sub_abs_8b_ina[5] = focus_pix_reg[2][5];
        end
        169: begin
            sub_abs_8b_ina[0] = focus_pix_reg[3][0];
            sub_abs_8b_ina[1] = focus_pix_reg[3][1];
            sub_abs_8b_ina[2] = focus_pix_reg[3][2];
            sub_abs_8b_ina[3] = focus_pix_reg[3][3];
            sub_abs_8b_ina[4] = focus_pix_reg[3][4];
            sub_abs_8b_ina[5] = focus_pix_reg[3][5];
        end
        170: begin
            sub_abs_8b_ina[0] = focus_pix_reg[4][0];
            sub_abs_8b_ina[1] = focus_pix_reg[4][1];
            sub_abs_8b_ina[2] = focus_pix_reg[4][2];
            sub_abs_8b_ina[3] = focus_pix_reg[4][3];
            sub_abs_8b_ina[4] = focus_pix_reg[4][4];
            sub_abs_8b_ina[5] = focus_pix_reg[4][5];
        end
        171: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][0];
            sub_abs_8b_ina[1] = focus_pix_reg[1][0];
            sub_abs_8b_ina[2] = focus_pix_reg[2][0];
            sub_abs_8b_ina[3] = focus_pix_reg[3][0];
            sub_abs_8b_ina[4] = focus_pix_reg[4][0];
            sub_abs_8b_ina[5] = focus_pix_reg[5][0];
        end
        172: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][1];
            sub_abs_8b_ina[1] = focus_pix_reg[1][1];
            sub_abs_8b_ina[2] = focus_pix_reg[2][1];
            sub_abs_8b_ina[3] = focus_pix_reg[3][1];
            sub_abs_8b_ina[4] = focus_pix_reg[4][1];
            sub_abs_8b_ina[5] = focus_pix_reg[5][1];
        end
        173: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][2];
            sub_abs_8b_ina[1] = focus_pix_reg[1][2];
            sub_abs_8b_ina[2] = focus_pix_reg[2][2];
            sub_abs_8b_ina[3] = focus_pix_reg[3][2];
            sub_abs_8b_ina[4] = focus_pix_reg[4][2];
            sub_abs_8b_ina[5] = focus_pix_reg[5][2];
        end
        174: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][3];
            sub_abs_8b_ina[1] = focus_pix_reg[1][3];
            sub_abs_8b_ina[2] = focus_pix_reg[2][3];
            sub_abs_8b_ina[3] = focus_pix_reg[3][3];
            sub_abs_8b_ina[4] = focus_pix_reg[4][3];
            sub_abs_8b_ina[5] = focus_pix_reg[5][3];
        end
        175: begin
            sub_abs_8b_ina[0] = focus_pix_reg[0][4];
            sub_abs_8b_ina[1] = focus_pix_reg[1][4];
            sub_abs_8b_ina[2] = focus_pix_reg[2][4];
            sub_abs_8b_ina[3] = focus_pix_reg[3][4];
            sub_abs_8b_ina[4] = focus_pix_reg[4][4];
            sub_abs_8b_ina[5] = focus_pix_reg[5][4];
        end
        default: begin
            for(integer i=0; i<6; i+=1) begin
                sub_abs_8b_ina[i] = 0;
            end
        end
    endcase
end

//for sub inb
always @(*) begin
    case(cntr)
        166: begin
            sub_abs_8b_inb[0] = focus_pix_reg[1][0];
            sub_abs_8b_inb[1] = focus_pix_reg[1][1];
            sub_abs_8b_inb[2] = focus_pix_reg[1][2];
            sub_abs_8b_inb[3] = focus_pix_reg[1][3];
            sub_abs_8b_inb[4] = focus_pix_reg[1][4];
            sub_abs_8b_inb[5] = focus_pix_reg[1][5];
        end
        167: begin
            sub_abs_8b_inb[0] = focus_pix_reg[2][0];
            sub_abs_8b_inb[1] = focus_pix_reg[2][1];
            sub_abs_8b_inb[2] = focus_pix_reg[2][2];
            sub_abs_8b_inb[3] = focus_pix_reg[2][3];
            sub_abs_8b_inb[4] = focus_pix_reg[2][4];
            sub_abs_8b_inb[5] = focus_pix_reg[2][5];
        end
        168: begin
            sub_abs_8b_inb[0] = focus_pix_reg[3][0];
            sub_abs_8b_inb[1] = focus_pix_reg[3][1];
            sub_abs_8b_inb[2] = focus_pix_reg[3][2];
            sub_abs_8b_inb[3] = focus_pix_reg[3][3];
            sub_abs_8b_inb[4] = focus_pix_reg[3][4];
            sub_abs_8b_inb[5] = focus_pix_reg[3][5];
        end
        169: begin
            sub_abs_8b_inb[0] = focus_pix_reg[4][0];
            sub_abs_8b_inb[1] = focus_pix_reg[4][1];
            sub_abs_8b_inb[2] = focus_pix_reg[4][2];
            sub_abs_8b_inb[3] = focus_pix_reg[4][3];
            sub_abs_8b_inb[4] = focus_pix_reg[4][4];
            sub_abs_8b_inb[5] = focus_pix_reg[4][5];
        end
        170: begin
            sub_abs_8b_inb[0] = focus_pix_reg[5][0];
            sub_abs_8b_inb[1] = focus_pix_reg[5][1];
            sub_abs_8b_inb[2] = focus_pix_reg[5][2];
            sub_abs_8b_inb[3] = focus_pix_reg[5][3];
            sub_abs_8b_inb[4] = focus_pix_reg[5][4];
            sub_abs_8b_inb[5] = focus_pix_reg[5][5];
        end
        171: begin
            sub_abs_8b_inb[0] = focus_pix_reg[0][1];
            sub_abs_8b_inb[1] = focus_pix_reg[1][1];
            sub_abs_8b_inb[2] = focus_pix_reg[2][1];
            sub_abs_8b_inb[3] = focus_pix_reg[3][1];
            sub_abs_8b_inb[4] = focus_pix_reg[4][1];
            sub_abs_8b_inb[5] = focus_pix_reg[5][1];
        end
        172: begin
            sub_abs_8b_inb[0] = focus_pix_reg[0][2];
            sub_abs_8b_inb[1] = focus_pix_reg[1][2];
            sub_abs_8b_inb[2] = focus_pix_reg[2][2];
            sub_abs_8b_inb[3] = focus_pix_reg[3][2];
            sub_abs_8b_inb[4] = focus_pix_reg[4][2];
            sub_abs_8b_inb[5] = focus_pix_reg[5][2];
        end
        173: begin
            sub_abs_8b_inb[0] = focus_pix_reg[0][3];
            sub_abs_8b_inb[1] = focus_pix_reg[1][3];
            sub_abs_8b_inb[2] = focus_pix_reg[2][3];
            sub_abs_8b_inb[3] = focus_pix_reg[3][3];
            sub_abs_8b_inb[4] = focus_pix_reg[4][3];
            sub_abs_8b_inb[5] = focus_pix_reg[5][3];
        end
        174: begin
            sub_abs_8b_inb[0] = focus_pix_reg[0][4];
            sub_abs_8b_inb[1] = focus_pix_reg[1][4];
            sub_abs_8b_inb[2] = focus_pix_reg[2][4];
            sub_abs_8b_inb[3] = focus_pix_reg[3][4];
            sub_abs_8b_inb[4] = focus_pix_reg[4][4];
            sub_abs_8b_inb[5] = focus_pix_reg[5][4];
        end
        175: begin
            sub_abs_8b_inb[0] = focus_pix_reg[0][5];
            sub_abs_8b_inb[1] = focus_pix_reg[1][5];
            sub_abs_8b_inb[2] = focus_pix_reg[2][5];
            sub_abs_8b_inb[3] = focus_pix_reg[3][5];
            sub_abs_8b_inb[4] = focus_pix_reg[4][5];
            sub_abs_8b_inb[5] = focus_pix_reg[5][5];
        end
        default: begin
            for(integer i=0; i<6; i+=1) begin
                sub_abs_8b_inb[i] = 0;
            end
        end
    endcase
end

//for add 9b ina 
always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin
        add_9b_ina[0] = sub_abs_8b_out_reg[0]; 
        add_9b_ina[1] = sub_abs_8b_out_reg[1]; 
        add_9b_ina[2] = sub_abs_8b_out_reg[2]; 
    end
    else begin
        add_9b_ina[0] = 0; 
        add_9b_ina[1] = 0; 
        add_9b_ina[2] = 0; 
    end
end

always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin
        add_9b_ina[3] = greyed_pixel[23:16]; 
        add_9b_ina[4] = greyed_pixel[15:8]; 
        add_9b_ina[5] = greyed_pixel[7:0]; 
    end
    else begin
        add_9b_ina[3] = 0; 
        add_9b_ina[4] = 0; 
        add_9b_ina[5] = 0; 
    end
end


//for add 9b inb
always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin
        add_9b_inb[0] = sub_abs_8b_out_reg[5]; 
        add_9b_inb[1] = sub_abs_8b_out_reg[4]; 
        add_9b_inb[2] = sub_abs_8b_out_reg[3]; 
    end
    else begin
        add_9b_inb[0] = 0; 
        add_9b_inb[1] = 0; 
        add_9b_inb[2] = 0; 
    end
end

always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin
        case(cntr)
            26, 90, 154: begin
                add_9b_inb[3] = focus_pix_reg[0][0];
                add_9b_inb[4] = focus_pix_reg[0][1];
                add_9b_inb[5] = focus_pix_reg[0][2];
            end
            27, 91, 155: begin
                add_9b_inb[3] = focus_pix_reg[0][3];
                add_9b_inb[4] = focus_pix_reg[0][4];
                add_9b_inb[5] = focus_pix_reg[0][5];
            end
            28, 92, 156: begin
                add_9b_inb[3] = focus_pix_reg[1][0];
                add_9b_inb[4] = focus_pix_reg[1][1];
                add_9b_inb[5] = focus_pix_reg[1][2];
            end
            29, 93, 157: begin
                add_9b_inb[3] = focus_pix_reg[1][3];
                add_9b_inb[4] = focus_pix_reg[1][4];
                add_9b_inb[5] = focus_pix_reg[1][5];
            end
            30, 94, 158: begin
                add_9b_inb[3] = focus_pix_reg[2][0];
                add_9b_inb[4] = focus_pix_reg[2][1];
                add_9b_inb[5] = focus_pix_reg[2][2];
            end
            31, 95, 159: begin
                add_9b_inb[3] = focus_pix_reg[2][3];
                add_9b_inb[4] = focus_pix_reg[2][4];
                add_9b_inb[5] = focus_pix_reg[2][5];
            end
            32, 96, 160: begin
                add_9b_inb[3] = focus_pix_reg[3][0];
                add_9b_inb[4] = focus_pix_reg[3][1];
                add_9b_inb[5] = focus_pix_reg[3][2];
            end
            33, 97, 161: begin
                add_9b_inb[3] = focus_pix_reg[3][3];
                add_9b_inb[4] = focus_pix_reg[3][4];
                add_9b_inb[5] = focus_pix_reg[3][5];
            end
            34, 98, 162: begin
                add_9b_inb[3] = focus_pix_reg[4][0];
                add_9b_inb[4] = focus_pix_reg[4][1];
                add_9b_inb[5] = focus_pix_reg[4][2];
            end
            35, 99, 163: begin
                add_9b_inb[3] = focus_pix_reg[4][3];
                add_9b_inb[4] = focus_pix_reg[4][4];
                add_9b_inb[5] = focus_pix_reg[4][5];
            end
            36, 100, 164: begin
                add_9b_inb[3] = focus_pix_reg[5][0];
                add_9b_inb[4] = focus_pix_reg[5][1];
                add_9b_inb[5] = focus_pix_reg[5][2];
            end
            37, 101, 165: begin
                add_9b_inb[3] = focus_pix_reg[5][3];
                add_9b_inb[4] = focus_pix_reg[5][4];
                add_9b_inb[5] = focus_pix_reg[5][5];
            end
            default: begin
                add_9b_inb[3] = 0;
                add_9b_inb[4] = 0;
                add_9b_inb[5] = 0;
            end
        endcase
    end
    else begin
        add_9b_inb[3] = 0; 
        add_9b_inb[4] = 0; 
        add_9b_inb[5] = 0; 
    end
end


//for div in
always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE) begin 
        div_ina = contrast_reg[2];
    end
    else begin
        div_ina = 0;
    end
end

//in for exp add part 1
always @(*) begin
    if(cntr >= 64 && cntr <= 127) begin 
        exp_add_ina[0] = pix_reg[16] >> 1; 
        exp_add_inb[0] = pix_reg[17] >> 1; 
        exp_add_inc[0] = pix_reg[18] >> 1; 
        exp_add_ind[0] = pix_reg[19] >> 1; 
        exp_add_ine[0] = pix_reg[20] >> 1; 
        exp_add_inf[0] = pix_reg[21] >> 1; 
        exp_add_ing[0] = pix_reg[22] >> 1; 
        exp_add_inh[0] = pix_reg[23] >> 1; 
        exp_add_ina[1] = pix_reg[24] >> 1; 
        exp_add_inb[1] = pix_reg[25] >> 1; 
        exp_add_inc[1] = pix_reg[26] >> 1; 
        exp_add_ind[1] = pix_reg[27] >> 1; 
        exp_add_ine[1] = pix_reg[28] >> 1; 
        exp_add_inf[1] = pix_reg[29] >> 1; 
        exp_add_ing[1] = pix_reg[30] >> 1; 
        exp_add_inh[1] = pix_reg[31] >> 1; 
    end
    else begin
        exp_add_ina[0] = pix_reg[16] >> 2; 
        exp_add_inb[0] = pix_reg[17] >> 2; 
        exp_add_inc[0] = pix_reg[18] >> 2; 
        exp_add_ind[0] = pix_reg[19] >> 2; 
        exp_add_ine[0] = pix_reg[20] >> 2; 
        exp_add_inf[0] = pix_reg[21] >> 2; 
        exp_add_ing[0] = pix_reg[22] >> 2; 
        exp_add_inh[0] = pix_reg[23] >> 2; 
        exp_add_ina[1] = pix_reg[24] >> 2; 
        exp_add_inb[1] = pix_reg[25] >> 2; 
        exp_add_inc[1] = pix_reg[26] >> 2; 
        exp_add_ind[1] = pix_reg[27] >> 2; 
        exp_add_ine[1] = pix_reg[28] >> 2; 
        exp_add_inf[1] = pix_reg[29] >> 2; 
        exp_add_ing[1] = pix_reg[30] >> 2; 
        exp_add_inh[1] = pix_reg[31] >> 2; 
    end
end

//in for exp add part 2
always @(*) begin
    if(current_state == EXPO_READ_AND_WRITE || current_state == EXPO_WRITE || current_state == EXPO_OUTPUT) begin
        exp_add2_ina = exp_add_store_reg[0];
        exp_add2_inb = exp_add_store_reg[1];
        exp_add2_inc = exp_add_store_reg[2];
        exp_add2_ind = exp_add_store_reg[3];
        exp_add2_in_exp = expo_res_reg;
    end
    else begin
        exp_add2_ina = 0;
        exp_add2_inb = 0;
        exp_add2_inc = 0;
        exp_add2_ind = 0;
        exp_add2_in_exp = 0;
    end
end

//for storing middle signal
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer i=0; i<4; i+=1) exp_add_store_reg[i] <= 0;
    end
    else begin
        if(current_state == EXPO_READ_AND_WRITE) begin
            exp_add_store_reg[0] <= (wready_s_inf && rvalid_s_inf) ? exp_add_outa[0] : exp_add_store_reg[0];
            exp_add_store_reg[1] <= (wready_s_inf && rvalid_s_inf) ? exp_add_outb[0] : exp_add_store_reg[1];
            exp_add_store_reg[2] <= (wready_s_inf && rvalid_s_inf) ? exp_add_outa[1] : exp_add_store_reg[2];
            exp_add_store_reg[3] <= (wready_s_inf && rvalid_s_inf) ? exp_add_outb[1] : exp_add_store_reg[3];
        end
        else if(current_state == EXPO_WRITE) begin
            exp_add_store_reg[0] <= (wready_s_inf) ? exp_add_outa[0] : exp_add_store_reg[0];
            exp_add_store_reg[1] <= (wready_s_inf) ? exp_add_outb[0] : exp_add_store_reg[1];
            exp_add_store_reg[2] <= (wready_s_inf) ? exp_add_outa[1] : exp_add_store_reg[2];
            exp_add_store_reg[3] <= (wready_s_inf) ? exp_add_outb[1] : exp_add_store_reg[3];
        end
        else begin
            exp_add_store_reg[0] <= 0;
            exp_add_store_reg[1] <= 0;
            exp_add_store_reg[2] <= 0;
            exp_add_store_reg[3] <= 0;
        end
    end
end

Sub_abs_8b sub_abs_8b_0(.in_a(sub_abs_8b_ina[0]), .in_b(sub_abs_8b_inb[0]), .out(sub_abs_8b_out[0]));
Sub_abs_8b sub_abs_8b_1(.in_a(sub_abs_8b_ina[1]), .in_b(sub_abs_8b_inb[1]), .out(sub_abs_8b_out[1]));
Sub_abs_8b sub_abs_8b_2(.in_a(sub_abs_8b_ina[2]), .in_b(sub_abs_8b_inb[2]), .out(sub_abs_8b_out[2]));
Sub_abs_8b sub_abs_8b_3(.in_a(sub_abs_8b_ina[3]), .in_b(sub_abs_8b_inb[3]), .out(sub_abs_8b_out[3]));
Sub_abs_8b sub_abs_8b_4(.in_a(sub_abs_8b_ina[4]), .in_b(sub_abs_8b_inb[4]), .out(sub_abs_8b_out[4]));
Sub_abs_8b sub_abs_8b_5(.in_a(sub_abs_8b_ina[5]), .in_b(sub_abs_8b_inb[5]), .out(sub_abs_8b_out[5]));

Add_9b add_9b_0(.in_a(add_9b_ina[0]), .in_b(add_9b_inb[0]), .out(add_9b_out[0]));
Add_9b add_9b_1(.in_a(add_9b_ina[1]), .in_b(add_9b_inb[1]), .out(add_9b_out[1]));
Add_9b add_9b_2(.in_a(add_9b_ina[2]), .in_b(add_9b_inb[2]), .out(add_9b_out[2]));

Add_9b add_9b_3(.in_a(add_9b_ina[3]), .in_b(add_9b_inb[3]), .out(add_9b_out[3]));
Add_9b add_9b_4(.in_a(add_9b_ina[4]), .in_b(add_9b_inb[4]), .out(add_9b_out[4]));
Add_9b add_9b_5(.in_a(add_9b_ina[5]), .in_b(add_9b_inb[5]), .out(add_9b_out[5]));

Sixbysix_add six_add(.in_a(add_9b_out_reg[0]), .in_b(add_9b_out_reg[1]), .in_c(add_9b_out_reg[2]), .con_reg(contrast_reg[2]), .out_con(contrast_res_wire[2]), .out_sum(out_sum_wire));
Fourbyfour_add four_add(.sum_in(out_sum_wire), .con_reg(contrast_reg[1]), .out_con(contrast_res_wire[1]));
Twobytwo_add two_add(.in_a(add_9b_out_reg[2]), .con_reg(contrast_reg[0]), .out_con(contrast_res_wire[0]));

Divisor div(.in_a(div_ina), .out(div_out));
Comp_contrast cmpcon(.in_a(contrast_reg_2[0]), .in_b(contrast_reg_2[1]), .in_c(contrast_reg_2[2]), .out(cmp_res));
Expo_shifter exp_shift(.in_data(rdata_s_inf), .expo_mode(in_ratio_mode_reg), .out_data(expo_shifted_data));

Max_16_stage_1 max16_s1({pix_reg[0], pix_reg[1], pix_reg[2], pix_reg[3], pix_reg[4], pix_reg[5], pix_reg[6], pix_reg[7], pix_reg[8], pix_reg[9], pix_reg[10], pix_reg[11], pix_reg[12], pix_reg[13], pix_reg[14], pix_reg[15]}, {stage_comp[0], stage_comp[1], stage_comp[2], stage_comp[3], stage_comp[4], stage_comp[5], stage_comp[6], stage_comp[7]});
Max_16_stage_2 max16_s2({stage_reg[0], stage_reg[1], stage_reg[2], stage_reg[3], stage_reg[4], stage_reg[5], stage_reg[6], stage_reg[7]}, {max_temp, min_temp});

Expo_add_part1 exp_add_pt1_0(
    .in_a(exp_add_ina[0]), 
    .in_b(exp_add_inb[0]), 
    .in_c(exp_add_inc[0]), 
    .in_d(exp_add_ind[0]), 
    .in_e(exp_add_ine[0]), 
    .in_f(exp_add_inf[0]), 
    .in_g(exp_add_ing[0]), 
    .in_h(exp_add_inh[0]), 
    .out_a(exp_add_outa[0]), 
    .out_b(exp_add_outb[0])
);
Expo_add_part1 exp_add_pt1_1(
    .in_a(exp_add_ina[1]), 
    .in_b(exp_add_inb[1]), 
    .in_c(exp_add_inc[1]), 
    .in_d(exp_add_ind[1]), 
    .in_e(exp_add_ine[1]), 
    .in_f(exp_add_inf[1]), 
    .in_g(exp_add_ing[1]), 
    .in_h(exp_add_inh[1]), 
    .out_a(exp_add_outa[1]), 
    .out_b(exp_add_outb[1])
);

Expo_add_part2 exp_add_pt2(
    .in_a(exp_add2_ina),
    .in_b(exp_add2_inb), 
    .in_c(exp_add2_inc), 
    .in_d(exp_add2_ind),
    .in_exp(exp_add2_in_exp),
    .out(exp_add2_out)
);

endmodule

module Expo_add_part1(in_a, in_b, in_c, in_d, in_e, in_f, in_g, in_h, out_a, out_b);
    input [6:0] in_a, in_b, in_c, in_d, in_e, in_f, in_g, in_h;
    output reg [8:0] out_a, out_b;
    reg [7:0] tmp [0:3];
    always @(*) begin
        tmp[0] = in_a + in_b; 
        tmp[1] = in_c + in_d; 
        tmp[2] = in_e + in_f; 
        tmp[3] = in_g + in_h; 
        out_a = tmp[0] + tmp[1];
        out_b = tmp[2] + tmp[3];
    end
endmodule

module Expo_add_part2(in_a, in_b, in_c, in_d, in_exp, out);
    input [8:0] in_a, in_b, in_c, in_d;
    input [17:0] in_exp;
    output reg [17:0] out;
    always @(*) begin
        out = in_a + in_b + in_c + in_d + in_exp;
    end
endmodule

module Sub_abs_8b(in_a, in_b, out);
    input [7:0] in_a, in_b;
    output reg [8:0] out;
    wire [7:0] sub_a, sub_b;

    //assign sub_a = (in_a > in_b) ? in_a : in_b;
    //assign sub_b = (in_a > in_b) ? in_b : in_a;

    always @(*) begin
        out = (in_a > in_b) ? in_a - in_b : in_b - in_a;
    end
endmodule

module Add_9b(in_a, in_b, out);
    input [8:0] in_a, in_b;
    output [9:0] out;
    assign out = in_a + in_b;
endmodule

module Add_10b(in_a, in_b, out);
    input [9:0] in_a, in_b;
    output [10:0] out;
    assign out = in_a + in_b;
endmodule

module Add_11b(in_a, in_b, out);
    input [10:0] in_a, in_b;
    output [11:0] out;
    assign out = in_a + in_b;
endmodule

module Sixbysix_add(in_a, in_b, in_c, con_reg, out_con, out_sum);
    input [9:0] in_a, in_b, in_c;
    input [15:0] con_reg;
    output reg [10:0] out_sum;
    output reg [15:0] out_con;

    always @(*) begin
        out_sum = (in_b + in_c);
        out_con = (in_a + out_sum) + con_reg;
    end

endmodule

module Fourbyfour_add(sum_in, con_reg, out_con); 
    input [10:0] sum_in;
    input [15:0] con_reg;
    output reg[15:0] out_con;

    always @(*) begin
        out_con = sum_in + con_reg;        
    end
endmodule

module Twobytwo_add(in_a, con_reg, out_con);
    input [9:0] in_a;
    input [15:0] con_reg;
    output reg [15:0] out_con;
    always @(*) begin
        out_con = in_a + con_reg;
    end
endmodule

module Divisor(in_a, out);
    input [15:0] in_a;
    output reg [10:0] out;

    always @(*) begin
        out = in_a / 6'd36;
    end
endmodule

module Comp_contrast(in_a, in_b, in_c, out);
    input [15:0] in_a, in_b, in_c;
    output reg [7:0] out;
    reg [7:0] temp1, temp1_index;    

    always @(*) begin
        temp1 = (in_a >= in_b) ? in_a : in_b;
        temp1_index = (in_a >= in_b) ? 0 : 1;
        out = (temp1 >= in_c) ? temp1_index : 2;
    end

endmodule

module Expo_shifter(in_data, expo_mode, out_data);
    input [127:0] in_data;
    input [1:0] expo_mode;
    output reg [127:0] out_data;

    always @(*) begin
        case(expo_mode)   
            0: begin
                out_data[127:120] = in_data[127:120] >> 2;
                out_data[119:112] = in_data[119:112] >> 2;
                out_data[111:104] = in_data[111:104] >> 2;
                out_data[103:96]  = in_data[103:96] >> 2;
                out_data[95:88]   = in_data[95:88] >> 2;
                out_data[87:80]   = in_data[87:80] >> 2;
                out_data[79:72]   = in_data[79:72] >> 2;
                out_data[71:64]   = in_data[71:64] >> 2;
                out_data[63:56]   = in_data[63:56] >> 2;
                out_data[55:48]   = in_data[55:48] >> 2;
                out_data[47:40]   = in_data[47:40] >> 2;
                out_data[39:32]   = in_data[39:32] >> 2;
                out_data[31:24]   = in_data[31:24] >> 2;
                out_data[23:16]   = in_data[23:16] >> 2;
                out_data[15:8]    = in_data[15:8] >> 2;
                out_data[7:0]     = in_data[7:0] >> 2;
            end
            1: begin
                out_data[127:120] = in_data[127:120] >> 1;
                out_data[119:112] = in_data[119:112] >> 1;
                out_data[111:104] = in_data[111:104] >> 1;
                out_data[103:96]  = in_data[103:96] >> 1;
                out_data[95:88]   = in_data[95:88] >> 1;
                out_data[87:80]   = in_data[87:80] >> 1;
                out_data[79:72]   = in_data[79:72] >> 1;
                out_data[71:64]   = in_data[71:64] >> 1;
                out_data[63:56]   = in_data[63:56] >> 1;
                out_data[55:48]   = in_data[55:48] >> 1;
                out_data[47:40]   = in_data[47:40] >> 1;
                out_data[39:32]   = in_data[39:32] >> 1;
                out_data[31:24]   = in_data[31:24] >> 1;
                out_data[23:16]   = in_data[23:16] >> 1;
                out_data[15:8]    = in_data[15:8] >> 1;
                out_data[7:0]     = in_data[7:0] >> 1;
            end
            2: begin
                out_data = in_data;
            end
            3: begin
                out_data[127:120] = (in_data[127:120] > 127) ? 8'd255 : (in_data[127:120] << 1);
                out_data[119:112] = (in_data[119:112] > 127) ? 8'd255 : (in_data[119:112] << 1);
                out_data[111:104] = (in_data[111:104] > 127) ? 8'd255 : (in_data[111:104] << 1);
                out_data[103:96]  = (in_data[103:96] > 127) ? 8'd255 : (in_data[103:96] << 1);
                out_data[95:88]   = (in_data[95:88] > 127) ? 8'd255 : (in_data[95:88] << 1);
                out_data[87:80]   = (in_data[87:80] > 127) ? 8'd255 : (in_data[87:80] << 1);
                out_data[79:72]   = (in_data[79:72] > 127) ? 8'd255 : (in_data[79:72] << 1);
                out_data[71:64]   = (in_data[71:64] > 127) ? 8'd255 : (in_data[71:64] << 1);
                out_data[63:56]   = (in_data[63:56] > 127) ? 8'd255 : (in_data[63:56] << 1);
                out_data[55:48]   = (in_data[55:48] > 127) ? 8'd255 : (in_data[55:48] << 1);
                out_data[47:40]   = (in_data[47:40] > 127) ? 8'd255 : (in_data[47:40] << 1);
                out_data[39:32]   = (in_data[39:32] > 127) ? 8'd255 : (in_data[39:32] << 1);
                out_data[31:24]   = (in_data[31:24] > 127) ? 8'd255 : (in_data[31:24] << 1);
                out_data[23:16]   = (in_data[23:16] > 127) ? 8'd255 : (in_data[23:16] << 1);
                out_data[15:8]    = (in_data[15:8] > 127) ? 8'd255 : (in_data[15:8] << 1);
                out_data[7:0]     = (in_data[7:0] > 127) ? 8'd255 : (in_data[7:0] << 1);
            end
            default: out_data = in_data;
        endcase
    end
endmodule

module Expo_sumup(in_data, out_data);
    input [7:0] in_data [0:15];
    output reg [17:0] out_data;

    always @(*) begin
        out_data = in_data[0] + in_data[1] + in_data[2] + in_data[3] +
                   in_data[4] + in_data[5] + in_data[6] + in_data[7] +
                   in_data[8] + in_data[9] + in_data[10] + in_data[11] +
                   in_data[12] + in_data[13] + in_data[14] + in_data[15];
    end
endmodule

module Max_16_stage_1(in_data, out_data);
    input [7:0] in_data [0:15];
    output reg [7:0] out_data [0:7];

    reg [7:0] s_1_reg [0:15];

    always @(*) begin
        s_1_reg[0] = (in_data[0] > in_data[1]) ? in_data[0] : in_data[1];
        s_1_reg[1] = (in_data[0] > in_data[1]) ? in_data[1] : in_data[0];
        s_1_reg[2] = (in_data[2] > in_data[3]) ? in_data[2] : in_data[3];
        s_1_reg[3] = (in_data[2] > in_data[3]) ? in_data[3] : in_data[2];
        s_1_reg[4] = (in_data[4] > in_data[5]) ? in_data[4] : in_data[5];
        s_1_reg[5] = (in_data[4] > in_data[5]) ? in_data[5] : in_data[4];
        s_1_reg[6] = (in_data[6] > in_data[7]) ? in_data[6] : in_data[7];
        s_1_reg[7] = (in_data[6] > in_data[7]) ? in_data[7] : in_data[6];
        s_1_reg[8] = (in_data[8] > in_data[9]) ? in_data[8] : in_data[9];
        s_1_reg[9] = (in_data[8] > in_data[9]) ? in_data[9] : in_data[8];
        s_1_reg[10] = (in_data[10] > in_data[11]) ? in_data[10] : in_data[11];
        s_1_reg[11] = (in_data[10] > in_data[11]) ? in_data[11] : in_data[10];
        s_1_reg[12] = (in_data[12] > in_data[13]) ? in_data[12] : in_data[13];
        s_1_reg[13] = (in_data[12] > in_data[13]) ? in_data[13] : in_data[12];
        s_1_reg[14] = (in_data[14] > in_data[15]) ? in_data[14] : in_data[15];
        s_1_reg[15] = (in_data[14] > in_data[15]) ? in_data[15] : in_data[14];

        out_data[0] = (s_1_reg[0] > s_1_reg[2]) ? s_1_reg[0] : s_1_reg[2];
        out_data[1] = (s_1_reg[1] > s_1_reg[3]) ? s_1_reg[3] : s_1_reg[1];
        out_data[2] = (s_1_reg[4] > s_1_reg[6]) ? s_1_reg[4] : s_1_reg[6];
        out_data[3] = (s_1_reg[5] > s_1_reg[7]) ? s_1_reg[7] : s_1_reg[5];
        out_data[4] = (s_1_reg[8] > s_1_reg[10]) ? s_1_reg[8] : s_1_reg[10];
        out_data[5] = (s_1_reg[9] > s_1_reg[11]) ? s_1_reg[11] : s_1_reg[9];
        out_data[6] = (s_1_reg[12] > s_1_reg[14]) ? s_1_reg[12] : s_1_reg[14];
        out_data[7] = (s_1_reg[13] > s_1_reg[15]) ? s_1_reg[15] : s_1_reg[13];
    end

endmodule

module Max_16_stage_2(in_data, out_data);
    input [7:0] in_data [0:7];
    output reg [7:0] out_data [0:1];

    reg [7:0] s_1_reg [0:3];

    always @(*) begin
        s_1_reg[0] = (in_data[0] > in_data[2]) ? in_data[0] : in_data[2]; 
        s_1_reg[1] = (in_data[1] > in_data[3]) ? in_data[3] : in_data[1];
        s_1_reg[2] = (in_data[4] > in_data[6]) ? in_data[4] : in_data[6]; 
        s_1_reg[3] = (in_data[5] > in_data[7]) ? in_data[7] : in_data[5];

        out_data[0] = (s_1_reg[0] > s_1_reg[2]) ? s_1_reg[0] : s_1_reg[2];
        out_data[1] = (s_1_reg[1] > s_1_reg[3]) ? s_1_reg[3] : s_1_reg[1];
    end

endmodule

