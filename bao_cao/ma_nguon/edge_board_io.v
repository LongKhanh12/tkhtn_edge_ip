module edge_board_io(input wire clk, input wire rst_n, input wire [3:0] sw, btn,
 input wire [7:0] flags_in, output wire [7:0] signal_out,
 output wire [3:0] buttons, led);
 wire [3:0] clean_sw;
 genvar i;
 generate for(i=0;i<4;i=i+1) begin: filters
 debounce_input #(.CYCLES(1000000)) ds(clk,rst_n,sw[i],clean_sw[i]);
 debounce_input #(.CYCLES(1000000)) db(clk,rst_n,btn[i],buttons[i]);
 end endgenerate
 assign signal_out={4'b0,clean_sw};
 assign led=flags_in[3:0];
endmodule
