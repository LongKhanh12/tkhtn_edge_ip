`timescale 1ns/1ps
module edge_axi_ip (
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi_aclk, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET s_axi_aresetn" *)
 input wire s_axi_aclk,
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi_aresetn, POLARITY ACTIVE_LOW" *)
 input wire s_axi_aresetn,
 input wire [4:0] s_axi_awaddr, input wire [2:0] s_axi_awprot, input wire s_axi_awvalid, output wire s_axi_awready,
 input wire [31:0] s_axi_wdata, input wire [3:0] s_axi_wstrb, input wire s_axi_wvalid, output wire s_axi_wready,
 output wire [1:0] s_axi_bresp, output reg s_axi_bvalid, input wire s_axi_bready,
 input wire [4:0] s_axi_araddr, input wire [2:0] s_axi_arprot, input wire s_axi_arvalid, output wire s_axi_arready,
 output reg [31:0] s_axi_rdata, output wire [1:0] s_axi_rresp, output reg s_axi_rvalid, input wire s_axi_rready,
 input wire [7:0] signal_in, output wire [7:0] flags_out, output wire irq
);
 reg [7:0] rise_en, fall_en, clear_bits;
 reg aw_held, w_held;
 reg [4:0] aw_addr;
 reg [31:0] w_data;
 reg [3:0] w_strb;
 (* ASYNC_REG = "TRUE" *) reg [7:0] sync1, sync2;
 reg [7:0] previous, flags;
 wire [7:0] events = (sync2 & ~previous & rise_en) | (~sync2 & previous & fall_en);
 assign flags_out=flags;
 assign irq=|flags;
 assign s_axi_awready = ~aw_held && ~s_axi_bvalid;
 assign s_axi_wready = ~w_held && ~s_axi_bvalid;
 assign s_axi_bresp=2'b00;
 assign s_axi_arready=~s_axi_rvalid;
 assign s_axi_rresp=2'b00;
 always @(posedge s_axi_aclk) begin
  if (!s_axi_aresetn) begin
   aw_held<=0; w_held<=0; aw_addr<=0; w_data<=0; w_strb<=0;
   s_axi_bvalid<=0; s_axi_rvalid<=0; s_axi_rdata<=0;
   rise_en<=0; fall_en<=0; clear_bits<=0;
   sync1<=0; sync2<=0; previous<=0; flags<=0;
  end else begin
   sync1<=signal_in; sync2<=sync1; previous<=sync2;
   flags <= (flags & ~clear_bits) | events;
   clear_bits<=0;
   if (s_axi_awready && s_axi_awvalid) begin aw_held<=1; aw_addr<=s_axi_awaddr; end
   if (s_axi_wready && s_axi_wvalid) begin w_held<=1; w_data<=s_axi_wdata; w_strb<=s_axi_wstrb; end
   if (aw_held && w_held && !s_axi_bvalid) begin
    aw_held<=0; w_held<=0; s_axi_bvalid<=1;
    if (w_strb[0]) case (aw_addr[4:2])
     3'd0: rise_en<=w_data[7:0];
     3'd1: fall_en<=w_data[7:0];
     3'd3: clear_bits<=w_data[7:0];
     default: begin end
    endcase
   end else if (s_axi_bvalid && s_axi_bready) s_axi_bvalid<=0;
   if (s_axi_arready && s_axi_arvalid) begin
    s_axi_rvalid<=1;
    case (s_axi_araddr[4:2])
     3'd0: s_axi_rdata<={24'b0,rise_en};
     3'd1: s_axi_rdata<={24'b0,fall_en};
     3'd2: s_axi_rdata<={24'b0,flags};
     3'd4: s_axi_rdata<={24'b0,sync2};
     default: s_axi_rdata<=0;
    endcase
   end else if (s_axi_rvalid && s_axi_rready) s_axi_rvalid<=0;
  end
 end
endmodule
