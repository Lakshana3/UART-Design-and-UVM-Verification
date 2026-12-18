`timescale 1ns/1ps
module top;
 import uvm_pkg::*; import uart_pkg::*;
 bit clk=0;always #5 clk=~clk;
 uart_if vif(clk);
 uart_tx #(.CLKS_PER_BIT(CPB)) tx_dut(clk,vif.rst_n,vif.start,vif.tx_data,vif.tx,vif.busy);
 uart_rx #(.CLKS_PER_BIT(CPB)) rx_dut(clk,vif.rst_n,vif.rx,vif.rx_data,vif.valid,vif.frame_error);
 initial begin uvm_config_db#(virtual uart_if)::set(null,"*","vif",vif);run_test("uart_test");end
 initial begin #2000000;$fatal(1,"watchdog timeout");end
endmodule
