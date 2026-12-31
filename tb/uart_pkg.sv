package uart_pkg;
 import uvm_pkg::*;`include "uvm_macros.svh"
 localparam int CPB=8;
 class uart_item extends uvm_sequence_item;
   rand bit receive; rand bit [7:0] data;rand bit bad_stop;bit reset,false_start,reset_active;
   bit start,busy,busy_after,tx,rx,valid,frame_error;bit [7:0] rx_data;
   `uvm_object_utils(uart_item)
   function new(string n="uart_item");super.new(n);endfunction
 endclass
 class uart_sequence extends uvm_sequence #(uart_item);
   `uvm_object_utils(uart_sequence)
   function new(string n="uart_sequence");super.new(n);endfunction
   task send(bit r,bit [7:0] d,bit bad=0,bit rst=0,bit glitch=0);
     uart_item t=uart_item::type_id::create("t");start_item(t);t.receive=r;t.data=d;t.bad_stop=bad;t.reset=rst;t.false_start=glitch;finish_item(t);
   endtask
   task body();
     send(0,0,0,1);
     for(int i=0;i<256;i++) begin send(0,i);send(1,i);end
     // Every malformed byte must be rejected and followed by successful recovery.
     for(int i=0;i<256;i++) begin send(1,8'(i),1);send(1,8'(i));end
     send(1,0,0,0,1); // shorter than half a bit: false start
     send(1,8'h55);send(0,8'hFF);
     repeat(100) begin
       uart_item t=uart_item::type_id::create("random");
       start_item(t);if(!t.randomize() with {bad_stop==0;}) `uvm_fatal("RAND","failed")
       finish_item(t);
     end
     // Receive nonzero data before reset; then abort concurrent TX and RX.
     send(1,8'hA5);
     begin
       uart_item t=uart_item::type_id::create("active_reset");
       start_item(t);t.reset_active=1;t.data=8'h3C;finish_item(t);
     end
     send(0,8'hC3);send(1,8'h5A); // Check normal communication after reset.
   endtask
 endclass
 class uart_driver extends uvm_driver #(uart_item);
   `uvm_component_utils(uart_driver)
   virtual uart_if vif;
   function new(string n,uvm_component p);super.new(n,p);endfunction
   function void build_phase(uvm_phase p);super.build_phase(p);if(!uvm_config_db#(virtual uart_if)::get(this,"","vif",vif)) `uvm_fatal("VIF","missing interface") endfunction
   task serial_bit(bit b);
     @(negedge vif.clk);vif.rx=b;repeat(CPB-1) @(negedge vif.clk);
   endtask
   task run_phase(uvm_phase p);
     vif.rst_n=0;vif.start=0;vif.rx=1;vif.tx_data=0;
     forever begin
       seq_item_port.get_next_item(req);
       if(req.reset) begin @(negedge vif.clk);vif.rst_n=0;repeat(3) @(negedge vif.clk);vif.rst_n=1;end
       else if(req.reset_active) begin
         @(negedge vif.clk);while(vif.busy) @(negedge vif.clk);
         vif.tx_data=req.data;vif.start=1;vif.rx=0;
         @(negedge vif.clk);vif.start=0;
         repeat(CPB+1) @(negedge vif.clk); // Both engines now have an incomplete frame.
         vif.rst_n=0;vif.rx=1;
         repeat(3) @(negedge vif.clk);
         vif.rst_n=1;repeat(2) @(negedge vif.clk);
       end else if(req.false_start) begin
         @(negedge vif.clk);vif.rx=0;
         repeat(CPB/4) @(negedge vif.clk);
         vif.rx=1;repeat(2*CPB) @(negedge vif.clk);
       end else if(req.receive) begin
         serial_bit(0);for(int i=0;i<8;i++) serial_bit(req.data[i]);serial_bit(!req.bad_stop);
         serial_bit(1);serial_bit(1);
       end else begin
         @(negedge vif.clk);while(vif.busy) @(negedge vif.clk);
         vif.tx_data=req.data;vif.start=1;@(negedge vif.clk);vif.start=0;
         repeat(10*CPB+2) @(negedge vif.clk);
       end
       seq_item_port.item_done();
     end
   endtask
 endclass
 class uart_monitor extends uvm_monitor;
   `uvm_component_utils(uart_monitor)
   virtual uart_if vif;uvm_analysis_port #(uart_item) ap;
   function new(string n,uvm_component p);super.new(n,p);ap=new("ap",this);endfunction
   function void build_phase(uvm_phase p);super.build_phase(p);if(!uvm_config_db#(virtual uart_if)::get(this,"","vif",vif)) `uvm_fatal("VIF","missing interface") endfunction
   task run_phase(uvm_phase p);
     forever begin
       uart_item t;@(posedge vif.clk);t=uart_item::type_id::create("sample");
       t.reset=!vif.rst_n;t.start=vif.start;t.data=vif.tx_data;t.rx=vif.rx;t.busy=vif.busy;
       #1;t.tx=vif.tx;t.busy_after=vif.busy;t.valid=vif.valid;t.frame_error=vif.frame_error;t.rx_data=vif.rx_data;
       ap.write(t);
     end
   endtask
 endclass
 class uart_scoreboard extends uvm_subscriber #(uart_item);
   `uvm_component_utils(uart_scoreboard)
   bit [9:0] expected_frame;int tx_remaining,rx_age=-1;bit [7:0] rx_expected;
   bit tx_good, awaiting_recovery,in_reset;bit [7:0] rejected_byte;
   int tx_frames,rx_frames,bad_frames,errors,false_starts,reset_events,active_resets;bit exp_valid,exp_error;
   // Bitmaps count unique checked monitor observations, not generated items.
   bit [255:0] tx_hits,rx_hits,bad_hits,recovery_hits;
   covergroup cg with function sample(bit [1:0] kind,bit [7:0] d);
     option.per_instance=1;
     cp_kind: coverpoint kind {bins tx={0};bins rx_valid={1};bins rx_bad_stop={2};}
     cp_data: coverpoint d {bins all_bytes[]={ [0:255] };}
     cx_frame_byte: cross cp_kind,cp_data;
   endgroup
   function new(string n,uvm_component p);super.new(n,p);cg=new;endfunction
   function void write(uart_item t);
     bit false_start_seen;
     if(t.reset) begin
       if(!in_reset) begin
         reset_events++;
         if(tx_remaining>0 && rx_age>=0) active_resets++;
       end
       in_reset=1;
       // Monitor samples outputs after nonblocking reset assignments.
       if(t.tx!==1'b1 || t.busy_after!==1'b0 || t.valid!==1'b0 ||
          t.frame_error!==1'b0 || t.rx_data!==8'h00) begin
         errors++; `uvm_error("RESET","TX/RX output not reset to idle/zero")
       end
       tx_remaining=0;rx_age=-1;awaiting_recovery=0;return;
     end
     in_reset=0;
     if(t.start&&!t.busy) begin
       expected_frame={1'b1,t.data,1'b0};tx_remaining=10*CPB;tx_good=1;
     end
     if(tx_remaining>0) begin
       if(t.tx!==expected_frame[(10*CPB-tx_remaining)/CPB]) begin
         tx_good=0;errors++; `uvm_error("TX","serial bit mismatch")
       end
       tx_remaining--;
       if(tx_remaining==0) begin
         tx_frames++;
         if(tx_good) begin tx_hits[expected_frame[8:1]]=1;cg.sample(0,expected_frame[8:1]);end
       end
     end else if(t.tx!==1'b1) begin errors++; `uvm_error("TX","idle line not high") end
     exp_valid=0;exp_error=0;false_start_seen=0;
     // Decode input independently at fixed sample offsets from start edge.
     if(rx_age==-2) begin if(t.rx) rx_age=-1;end
     else if(rx_age==-1) begin if(!t.rx) begin rx_age=0;rx_expected=0;end end
     else begin
       rx_age++;
       if(rx_age==CPB/2 && t.rx) begin rx_age=-1;false_start_seen=1;end
       else if(rx_age>=CPB+CPB/2 && rx_age<9*CPB+CPB/2 && (rx_age-CPB/2)%CPB==0)
         rx_expected[(rx_age-CPB/2)/CPB-1]=t.rx;
       else if(rx_age==9*CPB+CPB/2) begin
         exp_valid=t.rx;exp_error=!t.rx;rx_age=t.rx?-1:-2;
         if(exp_valid) rx_frames++;else bad_frames++;
       end
     end
     if(t.valid!==exp_valid||t.frame_error!==exp_error||(exp_valid&&t.rx_data!==rx_expected)) begin
       errors++; `uvm_error("RX","receiver mismatched expected data or status")
       awaiting_recovery=0;
     end else begin
       if(false_start_seen) false_starts++;
       if(exp_error) begin
         bad_hits[rx_expected]=1;cg.sample(2,rx_expected);
         awaiting_recovery=1;rejected_byte=rx_expected;
       end
       if(exp_valid) begin
         rx_hits[t.rx_data]=1;cg.sample(1,t.rx_data);
         if(awaiting_recovery) begin recovery_hits[rejected_byte]=1;awaiting_recovery=0;end
       end
     end
   endfunction
   function void report_phase(uvm_phase p);
     `uvm_info("SUMMARY",$sformatf("TX=%0d RX=%0d framing=%0d errors=%0d coverage=%0.2f%%",tx_frames,rx_frames,bad_frames,errors,cg.get_inst_coverage()),UVM_LOW)
     `uvm_info("COVERAGE_CLOSURE",$sformatf("tx_bytes=%0d/256 rx_valid_bytes=%0d/256 rx_bad_bytes=%0d/256 recovery_bytes=%0d/256 false_starts=%0d reset_events=%0d active_resets=%0d",$countones(tx_hits),$countones(rx_hits),$countones(bad_hits),$countones(recovery_hits),false_starts,reset_events,active_resets),UVM_LOW)
     if(!((&tx_hits) && (&rx_hits) && (&bad_hits) && (&recovery_hits)) || false_starts==0 || reset_events!=2 || active_resets!=1 || errors || awaiting_recovery) begin
       for(int b=0;b<256;b++) begin
         if(!tx_hits[b]) `uvm_info("COVERAGE_HOLE",$sformatf("TX byte %02h",b),UVM_LOW)
         if(!rx_hits[b]) `uvm_info("COVERAGE_HOLE",$sformatf("RX valid byte %02h",b),UVM_LOW)
         if(!bad_hits[b]) `uvm_info("COVERAGE_HOLE",$sformatf("RX bad-stop byte %02h",b),UVM_LOW)
         if(!recovery_hits[b]) `uvm_info("COVERAGE_HOLE",$sformatf("Recovery after bad byte %02h",b),UVM_LOW)
       end
       `uvm_error("RESULT","UART checks or coverage closure failed")
     end
   endfunction
 endclass
 class uart_agent extends uvm_agent;
  `uvm_component_utils(uart_agent)
  uvm_sequencer #(uart_item) sq;uart_driver drv;uart_monitor mon;
  function new(string n,uvm_component p);super.new(n,p);endfunction
  function void build_phase(uvm_phase p);super.build_phase(p);sq=new("sq",this);drv=uart_driver::type_id::create("drv",this);mon=uart_monitor::type_id::create("mon",this);endfunction
  function void connect_phase(uvm_phase p);drv.seq_item_port.connect(sq.seq_item_export);endfunction
 endclass
 class uart_env extends uvm_env;
  `uvm_component_utils(uart_env)
  uart_agent ag;uart_scoreboard sb;
  function new(string n,uvm_component p);super.new(n,p);endfunction
  function void build_phase(uvm_phase p);super.build_phase(p);ag=uart_agent::type_id::create("ag",this);sb=uart_scoreboard::type_id::create("sb",this);endfunction
  function void connect_phase(uvm_phase p);ag.mon.ap.connect(sb.analysis_export);endfunction
 endclass
 class uart_test extends uvm_test;
  `uvm_component_utils(uart_test)
  uart_env env;
  function new(string n,uvm_component p);super.new(n,p);endfunction
  function void build_phase(uvm_phase p);super.build_phase(p);env=uart_env::type_id::create("env",this);endfunction
  task run_phase(uvm_phase p);uart_sequence s=uart_sequence::type_id::create("seq");p.raise_objection(this);s.start(env.ag.sq);p.drop_objection(this);endtask
 endclass
endpackage
