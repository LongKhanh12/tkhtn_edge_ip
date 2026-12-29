`timescale 1ns/1ps
module tb_edge_axi;
 reg clk=0,rst=0; always #5 clk=~clk;
 reg [4:0] awaddr=0,araddr=0; reg [2:0] awprot=0,arprot=0;
 reg awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
 reg [31:0] wdata=0; reg [3:0] wstrb=0; reg [7:0] ins=0;
 wire awready,wready,bvalid,arready,rvalid,irq; wire [1:0] bresp,rresp; wire [31:0] rdata; wire [7:0] flags;
 edge_axi_ip dut(clk,rst,awaddr,awprot,awvalid,awready,wdata,wstrb,wvalid,wready,bresp,bvalid,bready,araddr,arprot,arvalid,arready,rdata,rresp,rvalid,rready,ins,flags,irq);
 task send_aw(input [4:0] a); begin @(negedge clk); awaddr=a; awvalid=1; do @(posedge clk); while(!awready); @(negedge clk); awvalid=0; end endtask
 task send_w(input [31:0] d,input [3:0] st); begin @(negedge clk); wdata=d; wstrb=st; wvalid=1; do @(posedge clk); while(!wready); @(negedge clk); wvalid=0; end endtask
 task response; begin wait(bvalid); repeat(3) @(posedge clk); if(!bvalid || bresp!==0) $fatal(1,"write response"); @(negedge clk); bready=1; @(negedge clk); bready=0; end endtask
 task write_aw_first(input [4:0] a,input [31:0] d,input [3:0] st); begin send_aw(a); repeat(2) @(posedge clk); send_w(d,st); response; end endtask
 task write_w_first(input [4:0] a,input [31:0] d); begin send_w(d,4'hf); repeat(2) @(posedge clk); send_aw(a); response; end endtask
 task read_check(input [4:0] a,input [31:0] d); begin
 @(negedge clk); araddr=a; arvalid=1; do @(posedge clk); while(!arready); @(negedge clk); arvalid=0; wait(rvalid); repeat(3) @(posedge clk); if (!rvalid || rdata!==d || rresp!==0) begin $display("read %h got %h expected %h",a,rdata,d); $fatal(1); end
 @(negedge clk); rready=1; @(negedge clk); rready=0; end endtask
 initial begin
 repeat(4) @(negedge clk); rst=1;
 write_aw_first(0,32'h03,4'hf); write_w_first(4,32'h02); read_check(0,3); read_check(4,2);
 write_aw_first(0,32'hff,4'b0010); read_check(0,3);
 ins=3; repeat(6) @(posedge clk); read_check(8,3); if(!irq || flags!==3) $fatal(1,"rising");
 write_w_first(12,1); repeat(3) @(posedge clk); read_check(8,2);
 ins=1; repeat(6) @(posedge clk); read_check(8,2);
 write_aw_first(12,2,4'hf); repeat(4) @(posedge clk); read_check(8,0); if(irq) $fatal(1,"irq");
 ins=3; repeat(6) @(posedge clk); read_check(8,2); write_aw_first(12,2,4'hf); repeat(4) @(posedge clk);
 ins=1; repeat(6) @(posedge clk); read_check(8,2);
 read_check(16,1);
 $display("PASS: AXI split AW/W, WSTRB, backpressure, reads, edge flags, clear, IRQ"); $finish;
 end
 initial begin #20000; $fatal(1,"timeout"); end
endmodule
