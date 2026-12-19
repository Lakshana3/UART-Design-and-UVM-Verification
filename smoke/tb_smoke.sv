`timescale 1ns/1ps
module tb_smoke;
 localparam CPB=8;
 logic clk=0,rst_n=0,start=0,rx=1;
 logic [7:0] tx_data=0,rx_data;
 wire tx,busy,valid,frame_error;
 integer received=0,errors=0,sent=0;
 logic [7:0] last_data;
 always #5 clk=~clk;
 uart_tx #(.CLKS_PER_BIT(CPB)) tx_dut(.clk(clk),.rst_n(rst_n),.start(start),.data(tx_data),.tx(tx),.busy(busy));
 uart_rx #(.CLKS_PER_BIT(CPB)) rx_dut(.clk(clk),.rst_n(rst_n),.rx(rx),.data(rx_data),.valid(valid),.frame_error(frame_error));
 always @(posedge clk) begin
   #1;
   if(valid) begin received++;last_data=rx_data;end
   if(frame_error) errors++;
 end
 task transmit(input logic [7:0] b);
   logic [9:0] exp;
   exp={1'b1,b,1'b0};
   @(negedge clk);tx_data=b;start=1;
   for(integer i=0;i<10*CPB;i++) begin
     @(posedge clk); #2;
     if(tx!==exp[i/CPB] || busy!==1'b1) $fatal(1,"TX bit/length mismatch byte=%h cycle=%d",b,i);
     if(i==0) begin @(negedge clk);start=0;end
   end
   @(posedge clk); #2;
   if(busy!==0 || tx!==1) $fatal(1,"TX failed to return idle");
   sent++;
 endtask
 task serial_bit(input bit b);
   @(negedge clk); rx=b;repeat(CPB-1) @(negedge clk);
 endtask
 task receive_frame(input logic [7:0] b,input bit stop);
   integer before_rx,before_err;
   before_rx=received;before_err=errors;
   serial_bit(0);
   for(integer i=0;i<8;i++) serial_bit(b[i]);
   serial_bit(stop);serial_bit(1);serial_bit(1);
   if(stop) begin
     if(received!=before_rx+1 || errors!=before_err || last_data!==b) $fatal(1,"RX mismatch %h",b);
   end else if(received!=before_rx || errors!=before_err+1) $fatal(1,"RX framing error not detected");
 endtask
 initial begin
   repeat(3) @(negedge clk);rst_n=1;
   for(integer i=0;i<256;i++) begin transmit(i); receive_frame(i,1);end
   receive_frame(8'hA5,0);receive_frame(8'h55,1);
   $display("UART RTL SMOKE PASS: TX=%0d RX=%0d bad stop=%0d",sent,received,errors);$finish;
 end
 initial begin #1000000; $fatal(1,"timeout");end
endmodule
