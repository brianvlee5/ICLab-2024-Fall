//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//   (C) Copyright Laboratory System Integration and Silicon Implementation
//   All Right Reserved
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   ICLAB 2024 Fall
//   Lab01 Exercise		: Snack Shopping Calculator
//   Author     		  : Yu-Hsiang Wang
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   File Name   : SSC.v
//   Module Name : SSC
//   Release version : V1.0 (Release Date: 2024-09)
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################

module SSC(
    // Input signals
    card_num,
    input_money,
    snack_num,
    price, 
    // Output signals
    out_valid,
    out_change
);

//================================================================
//   INPUT AND OUTPUT DECLARATION                         
//================================================================
input [63:0] card_num;
input [8:0] input_money;
input [31:0] snack_num;
input [31:0] price;
output reg out_valid;
output reg [8:0] out_change;    

//================================================================
//    Wire & Registers 
//================================================================
// Declare the wire/reg you would use in your circuit
// remember 
// wire for port connection and cont. assignment
// reg for proc. assignment

wire [4:0] card_num_shifted [7:0];
wire [3:0] shifted_num [7:0];
wire [7:0] sum;
wire [7:0] item_price [7:0];
wire [7:0] sorted_price [7:0];
reg [8:0] change;

//================================================================
//    DESIGN
//================================================================

//validation

genvar i;
//generate
//  for (i = 0; i < 8; i = i + 1) begin 
//      assign card_num_shifted[i] = card_num[(4*(2*i+1))+3 : (4*(2*i+1))] << 1;
//  end
//endgenerate
//
//generate
//  for (i = 0; i < 8; i = i + 1) begin
//      spliter(.in(card_num_shifted[i][4:0]), .out(shifted_num[i][3:0]));
//  end
//endgenerate

generate
    for(i = 0; i < 8; i = i + 1) begin
        doubler(.in(card_num[(4*(2*i+1))+3 : (4*(2*i+1))]), .out(shifted_num[i]));
    end
endgenerate

assign sum = shifted_num[0] + card_num[4*0+3:4*0] +  
             shifted_num[1] + card_num[4*2+3:4*2] +
             shifted_num[2] + card_num[4*4+3:4*4] +
             shifted_num[3] + card_num[4*6+3:4*6] +
             shifted_num[4] + card_num[4*8+3:4*8] +
             shifted_num[5] + card_num[4*10+3:4*10] +
             shifted_num[6] + card_num[4*12+3:4*12] +
             shifted_num[7] + card_num[4*14+3:4*14];

valid_checker vc(.in(sum), .out(out_valid));

//sorter

generate
    for (i = 0; i < 8; i = i + 1) begin 
        //LUT_Mul(.in1(snack_num[4*i+3:4*i]), .in2(price[4*i+3:4*i]), .out(item_price[i]));
        mult4(.a(snack_num[4*i+3:4*i]), .b(price[4*i+3:4*i]), .out(item_price[i]));
        //assign item_price[i] = snack_num[4*i+3:4*i] * price[4*i+3:4*i];
    end
endgenerate

eight_input_sorter3  es1(
    .a(item_price[0]),
    .b(item_price[1]),
    .c(item_price[2]),
    .d(item_price[3]),
    .e(item_price[4]),
    .f(item_price[5]),
    .g(item_price[6]),
    .h(item_price[7]),
    .first(sorted_price[0]),
    .second(sorted_price[1]),
    .third(sorted_price[2]),
    .fourth(sorted_price[3]),
    .fifth(sorted_price[4]),
    .sixth(sorted_price[5]),
    .seventh(sorted_price[6]),
    .eighth(sorted_price[7])
);

//comparator
//reg [11:0] change;
//
//wire [11:0] sp [7:0];
//
//assign sp[0] = sorted_price[0];
//assign sp[1] = sorted_price[1] + sp[0];
//assign sp[2] = sorted_price[2] + sp[1];
//assign sp[3] = sorted_price[3] + sp[2];
//assign sp[4] = sorted_price[4] + sp[3];
//assign sp[5] = sorted_price[5] + sp[4];
//assign sp[6] = sorted_price[6] + sp[5];
//assign sp[7] = sorted_price[7] + sp[6];
//
//
//always @(*) begin
//    if(out_valid) begin
//        if(input_money >= sp[4]) begin
//            if(input_money >= sp[6]) begin
//                if(input_money >= sp[7]) begin
//                    change = sp[7];
//                end
//                else begin
//                    change = sp[6];
//                end
//            end
//            else begin
//                if(input_money >= sp[5]) begin
//                    change = sp[5];
//                end
//                else begin
//                    change = sp[4];
//                end
//            end
//        end
//        else begin
//            if(input_money >= sp[2]) begin
//                if(input_money >= sp[3]) begin
//                    change = sp[3];
//                end
//                else begin
//                    change = sp[2];
//                end
//            end
//            else begin
//                if(input_money >= sp[1]) begin
//                    change = sp[1];
//                end
//                else begin
//                    if(input_money >= sp[0]) begin
//                        change = sp[0];
//                    end
//                    else begin
//                        change = 0;
//                    end
//                end
//            end
//        end
//    end
//    else 
//        change = 0;
//end

assign out_change = change;

always @(*) begin
    if(out_valid) begin
        change = input_money;
        if(change < sorted_price[0]) begin
        end
        else begin
            change = change - sorted_price[0];
            if(change < sorted_price[1]) begin
            end
            else begin
                change = change - sorted_price[1];
                if(change < sorted_price[2]) begin
                end
                else begin
                    change = change - sorted_price[2];
                    if(change < sorted_price[3]) begin
                    end
                    else begin
                        change = change - sorted_price[3];
                        if(change < sorted_price[4]) begin
                        end
                        else begin
                            change = change - sorted_price[4];
                            if(change < sorted_price[5]) begin
                            end
                            else begin
                                change = change - sorted_price[5];
                                if(change < sorted_price[6]) begin
                                end
                                else begin
                                    change = change - sorted_price[6];
                                    if(change < sorted_price[7]) begin
                                    end
                                    else begin
                                        change = change - sorted_price[7];
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    else begin
        change = input_money;
    end
end

//always @(*) begin
//    if(out_valid) begin
//        if(input_money >= sorted_price[0]) begin
//            change = input_money - sorted_price[0];
//            if(change >= sorted_price[1]) begin
//                change = change - sorted_price[1];
//                if(change >= sorted_price[2]) begin
//                    change = change - sorted_price[2];
//                    if(change >= sorted_price[3]) begin
//                        change = change - sorted_price[3];
//                        if(change >= sorted_price[4]) begin
//                            change = change - sorted_price[4];
//                            if(change >= sorted_price[5]) begin
//                                change = change - sorted_price[5];
//                                if(change >= sorted_price[6]) begin
//                                    change = change - sorted_price[6];
//                                    if(change >= sorted_price[7]) begin
//                                        out_change = change - sorted_price[7];
//                                    end
//                                    else
//                                        out_change = change;
//                                end
//                                else
//                                    out_change = change;
//                            end
//                            else
//                                out_change = change;
//                        end
//                        else
//                            out_change = change;
//                    end
//                    else
//                        out_change = change;
//                end
//                else
//                    out_change = change;
//            end
//            else
//                out_change = change;
//        end
//        else
//            out_change = input_money;
//    end
//    else
//        out_change = input_money;
//end


endmodule

module money_checker(
    input out_valid,
    input [8:0] input_money,
    input [7:0] sorted_price,
    output reg [8:0] out_change
);

always @(*) begin
    if(out_valid && input_money > sorted_price)
        out_change = input_money - sorted_price;
    else 
        out_change = input_money;
end

endmodule

module eight_input_sorter_bbl(
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d,
    input [7:0] e,
    input [7:0] f,
    input [7:0] g,
    input [7:0] h,
    output [7:0] first,
    output [7:0] second,
    output [7:0] third,
    output [7:0] fourth,
    output [7:0] fifth,
    output [7:0] sixth,
    output [7:0] seventh,
    output [7:0] eighth
);

reg [7:0] arr [7:0];
reg [7:0] temp;

integer i, j;

always @(*) begin
    arr[0] = a; arr[1] = b; arr[2] = c; arr[3] = d; arr[4] = e; arr[5] = f; arr[6] = g; arr[7] = h;

    for(i=0; i<7; i+=1) begin
        for(j=0; j<7-i; j+=1) begin
            if(arr[j] > arr[j+1]) begin
                temp = arr[j];
                arr[j] = arr[j+1];
                arr[j+1] = temp;
            end
        end
    end
end

assign first = arr[7];
assign second = arr[6];
assign third = arr[5];
assign fourth = arr[4];
assign fifth = arr[3];
assign sixth = arr[2];
assign seventh = arr[1];
assign eighth = arr[0];


endmodule

module doubler(
    input [3:0] in,
    output reg [3:0] out
);
always @(*) begin
    case(in) 
        4'd1 : out = 4'd2;
        4'd2 : out = 4'd4;
        4'd3 : out = 4'd6;
        4'd4 : out = 4'd8;
        4'd5 : out = 4'd1;
        4'd6 : out = 4'd3;
        4'd7 : out = 4'd5;
        4'd8 : out = 4'd7;
        default : out = in;
    endcase
end 
endmodule

module eight_input_sorter3(
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d,
    input [7:0] e,
    input [7:0] f,
    input [7:0] g,
    input [7:0] h,
    output reg [7:0] first,
    output reg [7:0] second,
    output reg [7:0] third,
    output reg [7:0] fourth,
    output reg [7:0] fifth,
    output reg [7:0] sixth,
    output reg [7:0] seventh,
    output reg [7:0] eighth
);

always @(*) begin
    {first, second}   = (a>b) ? {a, b} : {b, a}; 
    {third, fourth}   = (c>d) ? {c, d} : {d, c};
    {fifth, sixth}    = (e>f) ? {e, f} : {f, e};
    {seventh, eighth} = (g>h) ? {g, h} : {h, g};
    
    {first, third} = (first>third) ? {first, third} : {third, first};
    {second, fourth} = (second>fourth) ? {second, fourth} : {fourth, second};
    {fifth, seventh} = (fifth>seventh) ? {fifth, seventh} : {seventh, fifth};
    {sixth, eighth} = (sixth>eighth) ? {sixth, eighth} : {eighth, sixth};

    {second, third} = (second>third) ? {second, third} : {third, second};
    {sixth, seventh} = (sixth>seventh) ? {sixth, seventh} : {seventh, sixth};

    {first, fifth} = (first>fifth) ? {first, fifth} : {fifth, first};
    {second, sixth} = (second>sixth) ? {second, sixth} : {sixth, second};
    {third, seventh} = (third>seventh) ? {third, seventh} : {seventh, third};
    {fourth, eighth} = (fourth>eighth) ? {fourth, eighth} : {eighth, fourth};

    {third, fifth} = (third>fifth) ? {third, fifth} : {fifth, third};
    {fourth, sixth} = (fourth>sixth) ? {fourth, sixth} : {sixth, fourth};

    {second, third} = (second>third) ? {second, third} : {third, second};
    {fourth, fifth} = (fourth>fifth) ? {fourth, fifth} : {fifth, fourth};
    {sixth, seventh} = (sixth> seventh) ? {sixth, seventh} : {seventh, sixth};
end

endmodule

module eight_input_sorter2(
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d,
    input [7:0] e,
    input [7:0] f,
    input [7:0] g,
    input [7:0] h,
    output [7:0] first,
    output [7:0] second,
    output [7:0] third,
    output [7:0] fourth,
    output [7:0] fifth,
    output [7:0] sixth,
    output [7:0] seventh,
    output [7:0] eighth
);

wire [7:0] lv2 [7:0];
wire [7:0] lv3 [7:0];
wire [7:0] lv4 [3:0];
wire [7:0] lv5 [5:0];
wire [7:0] lv6 [3:0];

//level 1
assign lv2[0] = (a>e)? a : e;
assign lv2[1] = (b>f)? b : f;
assign lv2[2] = (c>g)? c : g;
assign lv2[3] = (d>h)? d : h;
assign lv2[4] = (a>e)? e : a;
assign lv2[5] = (b>f)? f : b;
assign lv2[6] = (c>g)? g : c;
assign lv2[7] = (d>h)? h : d;

//level 2
assign lv3[0] = (lv2[0]>lv2[2])? lv2[0] : lv2[2];
assign lv3[1] = (lv2[1]>lv2[3])? lv2[1] : lv2[3];
assign lv3[2] = (lv2[0]>lv2[2])? lv2[2] : lv2[0];
assign lv3[3] = (lv2[1]>lv2[3])? lv2[3] : lv2[1];
assign lv3[4] = (lv2[4]>lv2[6])? lv2[4] : lv2[6];
assign lv3[5] = (lv2[5]>lv2[7])? lv2[5] : lv2[7];
assign lv3[6] = (lv2[4]>lv2[6])? lv2[6] : lv2[4];
assign lv3[7] = (lv2[5]>lv2[7])? lv2[7] : lv2[5];

//level 3
assign lv4[0] = (lv3[2]>lv3[4])? lv3[2] : lv3[4];
assign lv4[1] = (lv3[3]>lv3[5])? lv3[3] : lv3[5];
assign lv4[2] = (lv3[2]>lv3[4])? lv3[4] : lv3[2];
assign lv4[3] = (lv3[3]>lv3[5])? lv3[5] : lv3[3];

//level 4
assign lv5[0] = (lv3[0]>lv3[1])? lv3[1] : lv3[0];
assign lv5[1] = (lv4[0]>lv4[1])? lv4[0] : lv4[1];
assign lv5[2] = (lv4[0]>lv4[1])? lv4[1] : lv4[0];
assign lv5[3] = (lv4[2]>lv4[3])? lv4[2] : lv4[3];
assign lv5[4] = (lv4[2]>lv4[3])? lv4[3] : lv4[2];
assign lv5[5] = (lv3[6]>lv3[7])? lv3[6] : lv3[7];

//level 5
assign lv6[0] = (lv5[0]>lv5[3])? lv5[0] : lv5[3];
assign lv6[1] = (lv5[2]>lv5[5])? lv5[2] : lv5[5];
assign lv6[2] = (lv5[0]>lv5[3])? lv5[3] : lv5[0];
assign lv6[3] = (lv5[2]>lv5[5])? lv5[5] : lv5[2];

//final
assign first = (lv3[0]>lv3[1])? lv3[0] : lv3[1];
assign second = (lv6[0]>lv5[1])? lv6[0] : lv5[1];
assign third = (lv6[0]>lv5[1])? lv5[1] : lv6[0];
assign fourth = (lv6[1]>lv6[2])? lv6[1] : lv6[2];
assign fifth = (lv6[1]>lv6[2])? lv6[2] : lv6[1];
assign sixth = (lv5[4]>lv6[3])? lv5[4] : lv6[3];
assign seventh = (lv5[4]>lv6[3])? lv6[3] : lv5[4];
assign eighth = (lv3[6]>lv3[7])? lv3[7] : lv3[6];


endmodule

module eight_input_sorter(
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d,
    input [7:0] e,
    input [7:0] f,
    input [7:0] g,
    input [7:0] h,
    output [7:0] first,
    output [7:0] second,
    output [7:0] third,
    output [7:0] fourth,
    output [7:0] fifth,
    output [7:0] sixth,
    output [7:0] seventh,
    output [7:0] eighth
);

wire [7:0] lv2 [7:0];
wire [7:0] lv3 [5:0];
wire [7:0] lv4 [1:0];
wire [7:0] lv5 [1:0];

four_input_sorter fs1(
    .a(a),
    .b(b),
    .c(c),
    .d(d),
    .first(lv2[0]),
    .second(lv2[1]),
    .third(lv2[2]),
    .fourth(lv2[3])
);

four_input_sorter fs2(
    .a(e),
    .b(f),
    .c(g),
    .d(h),
    .first(lv2[4]),
    .second(lv2[5]),
    .third(lv2[6]),
    .fourth(lv2[7])
);

two_input_sorter ts1(
    .a(lv2[0]),
    .b(lv2[4]),
    .first(first),
    .second(lv3[0])
);

two_input_sorter ts2(
    .a(lv2[1]),
    .b(lv2[5]),
    .first(lv3[1]),
    .second(lv3[2])
);

two_input_sorter ts3(
    .a(lv2[2]),
    .b(lv2[6]),
    .first(lv3[3]),
    .second(lv3[4])
);

two_input_sorter ts4(
    .a(lv2[3]),
    .b(lv2[7]),
    .first(lv3[5]),
    .second(eighth)
);

two_input_sorter ts5(
    .a(lv3[0]),
    .b(lv3[1]),
    .first(second),
    .second(lv4[0])
);

two_input_sorter ts6(
    .a(lv3[4]),
    .b(lv3[5]),
    .first(lv4[1]),
    .second(seventh)
);

two_input_sorter ts7(
    .a(lv4[0]),
    .b(lv3[3]),
    .first(third),
    .second(lv5[0])
);


two_input_sorter ts8(
    .a(lv3[2]),
    .b(lv4[1]),
    .first(lv5[1]),
    .second(sixth)
);

two_input_sorter ts9(
    .a(lv5[0]),
    .b(lv5[1]),
    .first(fourth),
    .second(fifth)
);


endmodule

module two_input_sorter_port(
    //input signal
    input [7:0] a,
    input [7:0] b,
    //output signal
    output [15:0] out
);

assign out = (a>b)? {a, b} : {b, a} ;

endmodule

module two_input_sorter(
    //input signal
    a,
    b,
    //output signal
    first,
    second
);

input [7:0] a;
input [7:0] b;
output [7:0] first;
output [7:0] second;

wire a_bigger;

assign a_bigger = a>b;

assign first = (a_bigger)? a : b ;
assign second = (a_bigger)? b : a ;

endmodule

module four_input_sorter(
    // Input signals
    input [7:0] a,
    input [7:0] b,
    input [7:0] c,
    input [7:0] d,
    // Output signals
    output [7:0] first,
    output [7:0] second,
    output [7:0] third,
    output [7:0] fourth
);

    wire [7:0] lv2 [3:0];
    wire [7:0] lv3 [1:0];

    // Sort the first two inputs
    assign lv2[0] = (a > b) ? a : b;
    assign lv2[1] = (a > b) ? b : a;

    // Sort the second two inputs
    assign lv2[2] = (c > d) ? c : d;
    assign lv2[3] = (c > d) ? d : c;

    // Sort the first elements of the pairs
    assign first = (lv2[0] > lv2[2]) ? lv2[0] : lv2[2];
    assign lv3[0] = (lv2[0] > lv2[2]) ? lv2[2] : lv2[0];

    // Sort the second elements of the pairs
    assign fourth = (lv2[1] > lv2[3]) ? lv2[3] : lv2[1];
    assign lv3[1] = (lv2[1] > lv2[3]) ? lv2[1] : lv2[3];

    // Sort the middle two elements
    assign second = (lv3[0] > lv3[1]) ? lv3[0] : lv3[1];
    assign third = (lv3[0] > lv3[1]) ? lv3[1] : lv3[0];

endmodule


module valid_checker(
    //input signal
    in,
    //output signal
    out
);
input [7:0]in;
output reg out;

assign out = (in%10)? 1'b0 : 1'b1;

endmodule

module spliter(
    //input signals
    in,
    //output signals
    out
);

input [4:0] in;
output reg [3:0] out;

always @(*) begin
    case(in)
        5'd10 : out = 4'd1;
        5'd12 : out = 4'd3;
        5'd14 : out = 4'd5;
        5'd16 : out = 4'd7;
        5'd18 : out = 4'd9;
        default : out = in;
    endcase
end

endmodule

module mult4(
    input [3:0] a,
    input [3:0] b,
    output reg [7:0] out
);
integer i;
reg [7:0] addi;
reg [7:0] res;
always @(*) begin
    res = 8'b00000000; 
    addi = {4'b0000, b};
    for(i=0; i<4; i+=1) begin
        if(a[i]) begin
            res = res + addi;
        end
        addi = addi << 1;
    end
    out = res;
end

endmodule