module Handshake_syn #(parameter WIDTH=8) (
    sclk,
    dclk,
    rst_n,
    sready,
    din,
    dbusy,
    sidle,
    dvalid,
    dout,

    flag_handshake_to_clk1,
    flag_clk1_to_handshake,

    flag_handshake_to_clk2,
    flag_clk2_to_handshake
);

input sclk, dclk;
input rst_n;
input sready;
input [WIDTH-1:0] din;
input dbusy;
output sidle;
output reg dvalid;
output reg [WIDTH-1:0] dout;

// You can change the input / output of the custom flag ports
output reg flag_handshake_to_clk1;
input flag_clk1_to_handshake;

output flag_handshake_to_clk2;
input flag_clk2_to_handshake;

// Remember:
//   Don't modify the signal name
reg sreq;
wire dreq;
reg dack;
wire sack;

//===============================================================
//                      parameters & regs
//===============================================================
parameter WAIT_READ = 2'd0;
parameter WAIT_WRITE = 2'd1;
parameter IDLE = 2'd2;
parameter WAIT_REQ_LOW = 2'd3;

reg src_ctrl, dest_ctrl;
reg [1:0] s_current_state, s_next_state;
reg [1:0] d_current_state, d_next_state;
reg [WIDTH-1:0] data;

//===============================================================
//                       Source 
//===============================================================

always @(posedge sclk or negedge rst_n) begin
    if(!rst_n) 
        s_current_state <= WAIT_READ;
    else begin
        s_current_state <= s_next_state;
    end
end

always @(*) begin
    case(s_current_state) 
        WAIT_READ: begin
            if(sready)
                s_next_state = IDLE;
            else
                s_next_state = WAIT_READ;
        end
        IDLE: begin
            if(sack == sreq)
                s_next_state = WAIT_READ;
            else
                s_next_state = IDLE;
        end
        default: begin
            s_next_state = WAIT_READ;
        end
    endcase
end

NDFF_syn Ndff_syn_s(.D(dack), .Q(sack), .clk(sclk), .rst_n(rst_n));

assign sidle = (s_current_state == WAIT_READ) ? 1 : 0; 

always @(posedge sclk or negedge rst_n) begin
    if(!rst_n)
        sreq <= 0;
    else begin
        if(s_current_state == WAIT_READ && sready)
            sreq <= ~sreq;
        else
            sreq <= sreq;
    end
end


always @(posedge sclk or negedge rst_n) begin
    if(!rst_n) 
        data <= 0;
    else begin
        if(sready && s_current_state == WAIT_READ)
            data <= din;
        else
            data <= data;
    end
end

//===============================================================
//                    Destination
//===============================================================

always @(posedge dclk or negedge rst_n) begin
    if(!rst_n) 
        d_current_state <= IDLE;
    else begin
        d_current_state <= d_next_state;
    end
end

always @(*) begin
    case(d_current_state) 
        WAIT_WRITE: begin
            if(!dbusy)
                d_next_state = IDLE;
            else
                d_next_state = WAIT_WRITE;
        end
        IDLE: begin
            if(dack == ~dreq)
                d_next_state = WAIT_WRITE;
            else
                d_next_state = IDLE;
        end
        default: begin
            d_next_state = IDLE;
        end
    endcase
end

NDFF_syn Ndff_syn_d(.D(sreq), .Q(dreq), .clk(dclk), .rst_n(rst_n));

always @(posedge dclk or negedge rst_n) begin
    if(!rst_n)
        dack <= 0;
    else begin
        if(d_current_state == WAIT_WRITE && !dbusy)
            dack <= ~dack;
        else
            dack <= dack;
    end
end

always @(posedge dclk or negedge rst_n) begin
    if(!rst_n) begin
        dout <= 0;
        dvalid <= 0;
    end
    else begin
        if(d_current_state == WAIT_WRITE && !dbusy) begin
            dout <= data;
            dvalid <= 1;
        end
        else begin
            dout <= 0;
            dvalid <= 0;
        end
    end
end


endmodule