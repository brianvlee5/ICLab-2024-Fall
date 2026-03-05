module CLK_1_MODULE (
    clk,
    rst_n,
    in_valid,
	in_row,
    in_kernel,
    out_idle,
    handshake_sready,
    handshake_din,

    flag_handshake_to_clk1,
    flag_clk1_to_handshake,

	fifo_empty,
    fifo_rdata,
    fifo_rinc,
    out_valid,
    out_data,

    flag_clk1_to_fifo,
    flag_fifo_to_clk1
);
input clk;
input rst_n;
input in_valid;
input [17:0] in_row;
input [11:0] in_kernel;
input out_idle;
output reg handshake_sready;
output reg [29:0] handshake_din;
// You can use the the custom flag ports for your design
input  flag_handshake_to_clk1;
output flag_clk1_to_handshake;

input fifo_empty;
input [7:0] fifo_rdata;
output fifo_rinc;
output reg out_valid;
output reg [7:0] out_data;
// You can use the the custom flag ports for your design
output flag_clk1_to_fifo;
input flag_fifo_to_clk1;

//===============================================================
//                    Regs & Parameters
//===============================================================
reg [2:0] matrix_reg [0:5][0:5];
reg [2:0] kernel_reg [0:5][0:1][0:1];

reg [1:0] current_state, next_state;
reg [7:0] cntr;
reg [2:0] col_cntr;
reg [2:0] row_cntr;
reg [2:0] kernel_cntr;

reg flag_clk1_to_handshake_reg;

parameter IDLE = 2'd0;
parameter INPUT = 2'd1;
parameter SEND_AND_OUTPUT = 2'd2;
parameter OUTPUT = 2'd3;

//===============================================================
//                       FSM
//===============================================================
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
                next_state = INPUT;
            else
                next_state = IDLE;
        end
        INPUT: begin
            if(cntr == 5)
                next_state = SEND_AND_OUTPUT;
            else
                next_state = INPUT;
        end
        SEND_AND_OUTPUT: begin
            if(out_idle && row_cntr == 4 && col_cntr && kernel_cntr > 4) 
                next_state = OUTPUT;
            else
                next_state = SEND_AND_OUTPUT;
        end
        OUTPUT: begin
            if(cntr == 150)
                next_state = IDLE;
            else
                next_state = OUTPUT;
        end
        default: next_state = IDLE;
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        cntr <= 0;
    else begin
        case(current_state)
            INPUT: begin
                if(cntr > 4)
                    cntr <= 0;
                else
                    cntr <= cntr + 1;
            end
            OUTPUT, SEND_AND_OUTPUT: begin
                if(out_valid)
                    cntr <= cntr + 1;
                else
                    cntr <= cntr;
            end
            default: cntr <= 0;
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        col_cntr <= 0;
    else begin
        if(current_state == SEND_AND_OUTPUT) begin
            if(out_idle && handshake_sready) begin
                if(col_cntr > 0)
                    col_cntr <= 0;
                else
                    col_cntr <= col_cntr + 1;
            end
            else
                col_cntr <= col_cntr;
        end
        else
            col_cntr <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        row_cntr <= 0;
    else begin
        if(current_state == SEND_AND_OUTPUT) begin
            if(out_idle && col_cntr == 1 && handshake_sready) begin
                if(row_cntr > 3)
                    row_cntr <= 0;
                else
                    row_cntr <= row_cntr + 1;
            end
            else
                row_cntr <= row_cntr;
        end
        else
            row_cntr <= 0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        kernel_cntr <= 0;
    else begin
        if(current_state == SEND_AND_OUTPUT) begin
            if(out_idle && row_cntr == 4 && col_cntr && handshake_sready) begin
                if(kernel_cntr > 4)
                    kernel_cntr <= 0;
                else
                    kernel_cntr <= kernel_cntr + 1;
            end
            else
                kernel_cntr <= kernel_cntr;
        end
        else
            kernel_cntr <= 0;
    end
end


//===============================================================
//                       Design
//===============================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer  i=0; i<6; i+=1) begin
            for(integer j=0; j<6; j+=1) begin
                matrix_reg[i][j] <= 0;
            end
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid)
                    {matrix_reg[0][5], matrix_reg[0][4], matrix_reg[0][3], matrix_reg[0][2], matrix_reg[0][1], matrix_reg[0][0]} <= in_row;
                else
                    {matrix_reg[0][5], matrix_reg[0][4], matrix_reg[0][3], matrix_reg[0][2], matrix_reg[0][1], matrix_reg[0][0]} <= 0;
            end
            INPUT: begin
                {matrix_reg[cntr+1][5], matrix_reg[cntr+1][4], matrix_reg[cntr+1][3], matrix_reg[cntr+1][2], matrix_reg[cntr+1][1], matrix_reg[cntr+1][0]} <= in_row;
            end
            default: begin
                for(integer  i=0; i<6; i+=1) begin
                    for(integer j=0; j<6; j+=1) begin
                        matrix_reg[i][j] <= matrix_reg[i][j];
                    end
                end
            end
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<6; i+=1) begin
            kernel_reg[i][0][0] <= 0;
            kernel_reg[i][0][1] <= 0;
            kernel_reg[i][1][0] <= 0;
            kernel_reg[i][1][1] <= 0;
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid) begin
                    kernel_reg[0][0][0] <= in_kernel[2:0];
                    kernel_reg[0][0][1] <= in_kernel[5:3];
                    kernel_reg[0][1][0] <= in_kernel[8:6];
                    kernel_reg[0][1][1] <= in_kernel[11:9];
                end
                else begin
                    kernel_reg[0][0][0] <= 0; 
                    kernel_reg[0][0][1] <= 0; 
                    kernel_reg[0][1][0] <= 0; 
                    kernel_reg[0][1][1] <= 0; 
                end
            end
            INPUT: begin
                kernel_reg[cntr+1][0][0] <= in_kernel[2:0];
                kernel_reg[cntr+1][0][1] <= in_kernel[5:3];
                kernel_reg[cntr+1][1][0] <= in_kernel[8:6];
                kernel_reg[cntr+1][1][1] <= in_kernel[11:9];
            end
            default: begin
                for(integer i=0; i<6; i+=1) begin
                    kernel_reg[i][0][0] <= kernel_reg[i][0][0];
                    kernel_reg[i][0][1] <= kernel_reg[i][0][1];
                    kernel_reg[i][1][0] <= kernel_reg[i][1][0];
                    kernel_reg[i][1][1] <= kernel_reg[i][1][1];
                end
            end
        endcase
    end
end

//===============================================================
//                     For handshake
//===============================================================
reg [29:0] din_reg;

always @(*) begin
    handshake_din = din_reg;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        din_reg <= 0;
    else if(out_idle) begin
        din_reg <= {matrix_reg[row_cntr][3*col_cntr], 
                    matrix_reg[row_cntr][3*col_cntr+1], 
                    matrix_reg[row_cntr][3*col_cntr+2], 
                    matrix_reg[row_cntr+1][3*col_cntr], 
                    matrix_reg[row_cntr+1][3*col_cntr+1], 
                    matrix_reg[row_cntr+1][3*col_cntr+2], 
                    kernel_reg[kernel_cntr][0][0], 
                    kernel_reg[kernel_cntr][0][1], 
                    kernel_reg[kernel_cntr][1][0], 
                    kernel_reg[kernel_cntr][1][1]};
    end
    else
        din_reg <= din_reg;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        handshake_sready <= 0;
    else begin
        if(out_idle && current_state == SEND_AND_OUTPUT)
            handshake_sready <= 1;
        else
            handshake_sready <= 0;
    end
end

//always increment(but stop one round for read, memory needs time to read after increment)
assign fifo_rinc = ((current_state == SEND_AND_OUTPUT || current_state == OUTPUT) && out_valid == 0 && !fifo_empty);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        out_valid <= 0;
    else begin
        if(fifo_rinc && !fifo_empty)
            out_valid <= 1;
        else
            out_valid <= 0;
    end
end

always @(*) begin
    if(out_valid)
        out_data = fifo_rdata;
    else
        out_data = 0;
end


endmodule

module CLK_2_MODULE (
    clk,
    rst_n,
    in_valid,
    fifo_full,
    in_data,
    out_valid,
    out_data,
    busy,

    flag_handshake_to_clk2,
    flag_clk2_to_handshake,

    flag_fifo_to_clk2,
    flag_clk2_to_fifo
);

input clk;
input rst_n;
input in_valid;
input fifo_full;
input [29:0] in_data;
output reg out_valid;
output reg [7:0] out_data;
output reg busy;

// You can use the the custom flag ports for your design
input  flag_handshake_to_clk2;
output flag_clk2_to_handshake;

input  flag_fifo_to_clk2;
output flag_clk2_to_fifo;


//===============================================================
//                   parameters & reg
//===============================================================
parameter IDLE = 3'd0;
parameter CALCULATE_0 = 3'd1;
parameter OUTPUT_0 = 3'd2;
parameter CALCULATE_1 = 3'd3;
parameter OUTPUT_1 = 3'd4;

reg [2:0] current_state, next_state;
reg cntr;
reg [1:0] output_cntr;

reg [2:0] mult_ina [0:9];
reg [2:0] mult_inb [0:9];
reg [5:0] mult_out [0:9];
reg [5:0] mult_out_reg [0:9];
reg [2:0] data_in [0:9];

reg [5:0] add4_ina [0:1];
reg [5:0] add4_inb [0:1];
reg [5:0] add4_inc [0:1];
reg [5:0] add4_ind [0:1];
reg [7:0] add4_out [0:1];
reg [5:0] add_ina;
reg [5:0] add_inb;
reg [6:0] add_out;
reg [7:0] out_reg [0:1];
reg [7:0] temp_reg;

//===============================================================
//                   FSM
//===============================================================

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
                next_state = (cntr) ? CALCULATE_1 : CALCULATE_0;
            else
                next_state = IDLE;
        end
        CALCULATE_0: begin
            next_state = OUTPUT_0;
        end
        OUTPUT_0: begin
            if(output_cntr == 1 && !fifo_full)//will send the 2nd output to fifo
                next_state = IDLE;
            else
                next_state = OUTPUT_0;
        end
        CALCULATE_1: begin
            next_state = OUTPUT_1;
        end
        OUTPUT_1: begin
            if(output_cntr == 2 && !fifo_full)//will send the 3rd output to fifo
                next_state = IDLE;
            else
                next_state = OUTPUT_1;
        end
        default: begin
            next_state = 3'bxxx;
        end
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        cntr <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid)
                    cntr <= ~cntr;
                else
                    cntr <= cntr;
            end
            default: cntr <= cntr;
        endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        output_cntr <= 0;
    else begin
        case(current_state)
            OUTPUT_0, OUTPUT_1: begin
                if(!fifo_full)
                    output_cntr <= output_cntr + 1;
                else
                    output_cntr <= output_cntr;
            end
            default: begin
                output_cntr <= 0;
            end
        endcase
    end
end

//===============================================================
//                   Modules
//===============================================================

always @(*) begin
    data_in[0] = in_data[29:27];
    data_in[1] = in_data[26:24];
    data_in[2] = in_data[23:21];
    data_in[3] = in_data[20:18];
    data_in[4] = in_data[17:15];
    data_in[5] = in_data[14:12];
    data_in[6] = in_data[11:9];
    data_in[7] = in_data[8:6];
    data_in[8] = in_data[5:3];
    data_in[9] = in_data[2:0];
end

//for mult ina
always @(*) begin
    for(integer i=0; i<10; i+=1) begin
        mult_ina[i] = 0;
    end

    if(current_state == IDLE && in_valid) begin
        mult_ina[0] = data_in[0];
        mult_ina[1] = data_in[1];
        mult_ina[2] = data_in[3];
        mult_ina[3] = data_in[4];
        mult_ina[4] = data_in[1];
        mult_ina[5] = data_in[2];
        mult_ina[6] = data_in[4]; 
        mult_ina[7] = data_in[5]; 
        mult_ina[8] = (~cntr) ? data_in[2] : data_in[0];
        mult_ina[9] = (~cntr) ? data_in[5] : data_in[3];
    end
    else begin
        mult_ina[0] = 0;
        mult_ina[1] = 0;
        mult_ina[2] = 0;
        mult_ina[3] = 0;
        mult_ina[4] = 0;
        mult_ina[5] = 0;
        mult_ina[6] = 0; 
        mult_ina[7] = 0; 
        mult_ina[8] = 0; 
        mult_ina[9] = 0; 
    end
end

//for mult inb
always @(*) begin
    for(integer i=0; i<10; i+=1) begin
        mult_inb[i] = 0;
    end

    if(current_state == IDLE && in_valid) begin
        mult_inb[0] = data_in[6];
        mult_inb[1] = data_in[7];
        mult_inb[2] = data_in[8];
        mult_inb[3] = data_in[9];
        mult_inb[4] = data_in[6];
        mult_inb[5] = data_in[7];
        mult_inb[6] = data_in[8]; 
        mult_inb[7] = data_in[9]; 
        mult_inb[8] = (~cntr) ? data_in[6] : data_in[7];
        mult_inb[9] = (~cntr) ? data_in[8] : data_in[9];
    end
    else begin
        mult_inb[0] = 0;
        mult_inb[1] = 0;
        mult_inb[2] = 0;
        mult_inb[3] = 0;
        mult_inb[4] = 0;
        mult_inb[5] = 0;
        mult_inb[6] = 0; 
        mult_inb[7] = 0; 
        mult_inb[8] = 0; 
        mult_inb[9] = 0; 
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<10; i+=1) begin
            mult_out_reg[i] <= 0;
        end
    end
    else begin
        if(current_state == IDLE && in_valid) begin
            for(integer i=0; i<10; i+=1) begin
                mult_out_reg[i] <= mult_out[i];
            end
        end
        else begin
            for(integer i=0; i<10; i+=1) begin
                mult_out_reg[i] <= mult_out_reg[i];
            end
        end
    end
end


//for add4 in
always @(*) begin
    add4_ina[0] = 0;
    add4_inb[0] = 0;
    add4_inc[0] = 0;
    add4_ind[0] = 0;
    add4_ina[1] = 0;
    add4_inb[1] = 0;
    add4_inc[1] = 0;
    add4_ind[1] = 0;

    if(current_state == CALCULATE_0 || current_state == CALCULATE_1) begin
        add4_ina[0] = mult_out_reg[0];
        add4_inb[0] = mult_out_reg[1];
        add4_inc[0] = mult_out_reg[2];
        add4_ind[0] = mult_out_reg[3];
        add4_ina[1] = mult_out_reg[4];
        add4_inb[1] = mult_out_reg[5];
        add4_inc[1] = mult_out_reg[6];
        add4_ind[1] = mult_out_reg[7];
    end
    else begin
        add4_ina[0] = 0;
        add4_inb[0] = 0;
        add4_inc[0] = 0;
        add4_ind[0] = 0;
        add4_ina[1] = 0;
        add4_inb[1] = 0;
        add4_inc[1] = 0;
        add4_ind[1] = 0;
    end
end

//for out reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        out_reg[0] <= 0;
        out_reg[1] <= 0;
    end
    else begin
        if(current_state == CALCULATE_0 || current_state == CALCULATE_1) begin
            out_reg[0] <= add4_out[0];
            out_reg[1] <= add4_out[1];
        end
        else begin
            out_reg[0] <= out_reg[0];
            out_reg[1] <= out_reg[1];
        end
    end
end

//temp for the splited
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        temp_reg <= 0;
    end
    else begin
        if(current_state == CALCULATE_0) begin
            temp_reg <= mult_out_reg[8] + mult_out_reg[9];
        end
        else if(current_state == CALCULATE_1) begin
            temp_reg <= mult_out_reg[8] + mult_out_reg[9] + temp_reg;
        end
        else begin
            temp_reg <= temp_reg;
        end
    end
end

Mult_3b mult0(.in_a(mult_ina[0]), .in_b(mult_inb[0]), .out(mult_out[0]));
Mult_3b mult1(.in_a(mult_ina[1]), .in_b(mult_inb[1]), .out(mult_out[1]));
Mult_3b mult2(.in_a(mult_ina[2]), .in_b(mult_inb[2]), .out(mult_out[2]));
Mult_3b mult3(.in_a(mult_ina[3]), .in_b(mult_inb[3]), .out(mult_out[3]));
Mult_3b mult4(.in_a(mult_ina[4]), .in_b(mult_inb[4]), .out(mult_out[4]));
Mult_3b mult5(.in_a(mult_ina[5]), .in_b(mult_inb[5]), .out(mult_out[5]));
Mult_3b mult6(.in_a(mult_ina[6]), .in_b(mult_inb[6]), .out(mult_out[6]));
Mult_3b mult7(.in_a(mult_ina[7]), .in_b(mult_inb[7]), .out(mult_out[7]));
Mult_3b mult8(.in_a(mult_ina[8]), .in_b(mult_inb[8]), .out(mult_out[8]));
Mult_3b mult9(.in_a(mult_ina[9]), .in_b(mult_inb[9]), .out(mult_out[9]));

Add_6b_4in add4_0(.in_a(add4_ina[0]), .in_b(add4_inb[0]), .in_c(add4_inc[0]), .in_d(add4_ind[0]), .out(add4_out[0]));
Add_6b_4in add4_1(.in_a(add4_ina[1]), .in_b(add4_inb[1]), .in_c(add4_inc[1]), .in_d(add4_ind[1]), .out(add4_out[1]));


//===============================================================
//                   Output
//===============================================================

always @(*) begin
    if(current_state == IDLE) 
        busy = 0;
    else
        busy = 1;
end

//out valid
always @(*) begin
    if((current_state == OUTPUT_0 || current_state == OUTPUT_1) && !fifo_full) 
        out_valid = 1;
    else
        out_valid = 0;
end

always @(*) begin
    out_data = 0;
    case(current_state)
        OUTPUT_0: begin
            if(output_cntr == 0)
                out_data = out_reg[0];
            else if(output_cntr == 1)
                out_data = out_reg[1];
            else
                out_data = 0;
        end
        OUTPUT_1: begin
            case(output_cntr)
                0: out_data = temp_reg;
                1: out_data = out_reg[0];
                2: out_data = out_reg[1];
                default: out_data = 0;
            endcase
        end
    endcase
end



endmodule

module Mult_3b(in_a, in_b, out);
    input [2:0] in_a, in_b;
    output [5:0] out;
    assign out = in_a * in_b;
endmodule

module Add_6b(in_a, in_b, out);
    input [5:0] in_a, in_b;
    output [6:0] out;
    assign out = in_a + in_b;
endmodule

module Add_6b_4in(in_a, in_b, in_c, in_d, out);
    input [5:0] in_a, in_b, in_c, in_d;
    output [7:0] out;
    assign out = in_a + in_b + in_c + in_d;
endmodule