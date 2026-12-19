`timescale 1ns/1ps
module uart_rx #(parameter int CLKS_PER_BIT=8)(input logic clk,rst_n,rx,output logic [7:0] data,output logic valid,frame_error);
 typedef enum logic[2:0] {IDLE,START,DATA,STOP,RECOVER} state_t;
 state_t state; integer ticks,idx;logic [7:0] shift;
 // Intended for synchronous sampled serial input; use a synchronizer for hardware CDC.
 always_ff @(posedge clk) begin
   if(!rst_n) begin state<=IDLE;ticks<=0;idx<=0;shift<=0;data<=0;valid<=0;frame_error<=0;end
   else begin
     valid<=0;frame_error<=0;
     case(state)
       IDLE: if(!rx) begin state<=START;ticks<=0;end
       START: if(ticks==CLKS_PER_BIT/2-1) begin ticks<=0;idx<=0;state<=rx?IDLE:DATA;end else ticks<=ticks+1;
       DATA: if(ticks==CLKS_PER_BIT-1) begin ticks<=0;shift[idx]<=rx;if(idx==7) state<=STOP;else idx<=idx+1;end else ticks<=ticks+1;
       STOP: if(ticks==CLKS_PER_BIT-1) begin ticks<=0;state<=IDLE;if(rx) begin data<=shift;valid<=1;end else begin frame_error<=1;state<=RECOVER;end end else ticks<=ticks+1;
       RECOVER: if(rx) state<=IDLE;
       default: state<=IDLE;
     endcase
   end
 end
endmodule
