`timescale 1ns/1ps
module uart_tx #(parameter int CLKS_PER_BIT=8)(input logic clk,rst_n,start,input logic [7:0] data,output logic tx,busy);
 logic [9:0] frame;integer ticks,idx;
 assign tx=busy?frame[idx]:1'b1;
 always_ff @(posedge clk) begin
   if(!rst_n) begin busy<=0;frame<=10'h3ff;ticks<=0;idx<=0;end
   else if(!busy) begin
     if(start) begin frame<={1'b1,data,1'b0};busy<=1;ticks<=0;idx<=0;end
   end else if(ticks==CLKS_PER_BIT-1) begin
     ticks<=0;if(idx==9) begin busy<=0;idx<=0;end else idx<=idx+1;
   end else ticks<=ticks+1;
 end
endmodule
