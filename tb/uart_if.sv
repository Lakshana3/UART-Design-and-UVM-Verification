`timescale 1ns/1ps
interface uart_if(input logic clk);
 logic rst_n, start,tx, busy,rx,valid,frame_error; logic [7:0] tx_data,rx_data;
 assert property (@(posedge clk) disable iff(!rst_n) !(valid&&frame_error));
 assert property (@(posedge clk) disable iff(!rst_n) !busy |-> tx);
endinterface
