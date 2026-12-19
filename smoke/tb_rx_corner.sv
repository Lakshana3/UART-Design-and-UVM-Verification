`timescale 1ns/1ps
module rx_corner #(parameter CPB=8)(output reg done=0);
 reg clk=0,rst_n=0,rx=1;
 wire [7:0] data;wire valid,frame_error;
 uart_rx #(.CLKS_PER_BIT(CPB)) dut(.*);
 always #5 clk=~clk;
 reg [7:0] expected[0:255];
 integer received=0,errors=0;
 always @(posedge clk) begin
    #1;
    if(valid) begin
       if(received>=256||data!==expected[received])$fatal(1,"RX CPB=%0d received=%0d got=%h",CPB,received,data);
       received++;
    end
    if(frame_error) errors++;
 end
 task serial_bit(input bit x);
    begin @(negedge clk);rx=x;repeat(CPB-1) @(negedge clk);end
 endtask
 task frame(input [7:0] x,input bit stop_bit);
    integer j;
    begin serial_bit(0);for(j=0;j<8;j++) serial_bit(x[j]);serial_bit(stop_bit);end
 endtask
 integer i;
 initial begin
   for(i=0;i<256;i++)expected[i]=i;
   repeat(3) @(negedge clk);rst_n=1;
   // Short false start rejected at start midpoint.
   @(negedge clk);rx=0;@(negedge clk);rx=1;repeat(CPB*2) @(negedge clk);
   if(received!=0||errors!=0)$fatal(1,"false start accepted");
   // Full byte stream with no extra idle gap between contiguous frames.
   for(i=0;i<256;i++)frame(i,1);
   serial_bit(1);
   if(received!=256||errors!=0)$fatal(1,"stream count CPB=%0d received=%0d",CPB,received);
   frame(8'h55,0);serial_bit(0);serial_bit(1);serial_bit(1);
   if(received!=256||errors!=1)$fatal(1,"bad stop/recovery CPB=%0d",CPB);
   // Reset during reception clears incomplete frame.
   serial_bit(0);serial_bit(1);@(negedge clk);rst_n=0;rx=1;
   repeat(3) @(negedge clk);rst_n=1;repeat(CPB*12) @(negedge clk);
   if(received!=256||errors!=1)$fatal(1,"ghost frame after reset");
   $display("UART RX CORNER PASS CPB=%0d bytes=%0d framing_errors=%0d",CPB,received,errors);
   done=1;
 end
endmodule
module tb_rx_corner;
 wire [2:0] done;
 rx_corner #(4) c0(done[0]);rx_corner #(8) c1(done[1]);rx_corner #(16) c2(done[2]);
 initial begin wait(&done);$display("UART RX CORNER REGRESSION PASS");$finish;end
 initial begin #600000;$fatal(1,"timeout");end
endmodule
