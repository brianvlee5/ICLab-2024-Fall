module FIFO_syn #(parameter WIDTH=8, parameter WORDS=64) (
    wclk,
    rclk,
    rst_n,
    winc,
    wdata,
    wfull,
    rinc,
    rdata,
    rempty,

    flag_fifo_to_clk2,
    flag_clk2_to_fifo,

    flag_fifo_to_clk1,
	flag_clk1_to_fifo
);

input wclk, rclk;
input rst_n;
input winc;
input [WIDTH-1:0] wdata;
output reg wfull;
input rinc;
output reg [WIDTH-1:0] rdata;
output reg rempty;

// You can change the input / output of the custom flag ports
output  flag_fifo_to_clk2;
input flag_clk2_to_fifo;

output flag_fifo_to_clk1;
input flag_clk1_to_fifo;

wire [WIDTH-1:0] rdata_q;

// Remember: 
//   wptr and rptr should be gray coded
//   Don't modify the signal name
reg [$clog2(WORDS):0] wptr;
reg [$clog2(WORDS):0] rptr;


reg [$clog2(WORDS):0] waddr;
reg [$clog2(WORDS):0] raddr;
reg [$clog2(WORDS):0] rq2_wptr;
reg [$clog2(WORDS):0] wq2_rptr;
wire rempty_next;
wire wfull_next;
wire [$clog2(WORDS):0] rptr_next, wptr_next;
wire [$clog2(WORDS):0] waddr_next, raddr_next;
wire WENa;

//===============================================================
//                      Nexts
//===============================================================

//decide next rptr(use next addr)
assign rptr_next = raddr_next ^ (raddr_next >> 1);
assign wptr_next = waddr_next ^ (waddr_next >> 1);

//decide next addr(can increment or not)
assign waddr_next = waddr + (winc & ~wfull);
assign raddr_next = raddr + (rinc & ~rempty);

//check if next increment will cause full or empty, if yes, next move has to detect full or empty
assign wfull_next = ({~wptr_next[$clog2(WORDS):$clog2(WORDS)-1], wptr_next[$clog2(WORDS)-2:0]} == wq2_rptr);
assign rempty_next = (rptr_next == rq2_wptr);

//===============================================================
//                    Read
//===============================================================

always @(posedge rclk or negedge rst_n) begin
    if(!rst_n) begin 
        rptr <= 0;
        rempty <= 1;
        raddr <= 0;
    end
    else begin
        rptr <= rptr_next;
        rempty <= rempty_next;
        raddr <= raddr_next;
    end
end

NDFF_BUS_syn #(.WIDTH(7)) ndff_bus_r(.D(wptr), .Q(rq2_wptr), .clk(rclk), .rst_n(rst_n));

//===============================================================
//                    Write
//===============================================================

always @(posedge wclk or negedge rst_n) begin
    if(!rst_n) begin
        waddr <= 0;
        wfull <= 0;
        wptr <= 0;
    end
    else if(!wfull) begin
        waddr <= waddr_next;
        wfull <= wfull_next;
        wptr <= wptr_next;
    end
    else begin
        waddr <= waddr;
        wfull <= wfull;
        wptr <= wptr;
    end
end

NDFF_BUS_syn #(.WIDTH(7)) ndff_bus_w(.D(rptr), .Q(wq2_rptr), .clk(wclk), .rst_n(rst_n));


//===============================================================
//                       Modules
//===============================================================
wire [7:0] dump;

DUAL_64X8X1BM1 u_dual_sram(
    .A0(waddr[0]), .A1(waddr[1]), .A2(waddr[2]), .A3(waddr[3]), .A4(waddr[4]), .A5(waddr[5]), // Address lines for Port A
    .B0(raddr[0]), .B1(raddr[1]), .B2(raddr[2]), .B3(raddr[3]), .B4(raddr[4]), .B5(raddr[5]), // Address lines for Port B
    .DOA0(dump[0]), .DOA1(dump[1]), .DOA2(dump[2]), .DOA3(dump[3]), .DOA4(dump[4]),                   // Data Output lines for Port A
    .DOA5(dump[5]), .DOA6(dump[6]), .DOA7(dump[7]),
    .DOB0(rdata_q[0]), .DOB1(rdata_q[1]), .DOB2(rdata_q[2]), .DOB3(rdata_q[3]),                // Data Output lines for Port B
    .DOB4(rdata_q[4]), .DOB5(rdata_q[5]), .DOB6(rdata_q[6]), .DOB7(rdata_q[7]),
    .DIA0(wdata[0]), .DIA1(wdata[1]), .DIA2(wdata[2]), .DIA3(wdata[3]),                // Data Input lines for Port A
    .DIA4(wdata[4]), .DIA5(wdata[5]), .DIA6(wdata[6]), .DIA7(wdata[7]),
    .DIB0(1'b0), .DIB1(1'b0), .DIB2(1'b0), .DIB3(1'b0),                                // Data Input lines for Port B (unused, tied to 0)
    .DIB4(1'b0), .DIB5(1'b0), .DIB6(1'b0), .DIB7(1'b0),
    .WEAN(WENa), .WEBN(1'b1),                                                          // Write Enable for Port A and B (active low)
    .CKA(wclk), .CKB(rclk),                                                            // Clocks for Port A and B
    .CSA(1'b1), .CSB(1'b1),                                                            // Chip Select for Port A and B (enabled)
    .OEA(1'b1), .OEB(1'b1)                                                             // Output Enable for Port A and B (enabled)
);

assign WENa = ~(winc & !wfull);

//if wptr/rptr has changed before the other side gets the rq2/wq2, pseudo full/empty will happen, but won't affect functionality
always @(posedge rclk or negedge rst_n) begin
    if(!rst_n) 
        rdata <= 0;
    else begin
        if(rinc & !rempty)
            rdata <= rdata_q;
        else
            rdata <= rdata;
    end
end


endmodule
