`timescale 1ns / 1ps
// Arty A7: four switch edge flags, one push button clears each flag.
module edge_arty_top #(parameter integer DEBOUNCE_CYCLES = 1000000) (
    input wire clk100, input wire resetn,
    input wire [3:0] sw, input wire [3:0] btn,
    output wire [3:0] led
);
    (* ASYNC_REG = "TRUE" *) reg [1:0] reset_sync = 2'b00;
    always @(posedge clk100 or negedge resetn)
        if (!resetn) reset_sync <= 2'b00;
        else reset_sync <= {reset_sync[0], 1'b1};
    wire rst_n = reset_sync[1];
    wire [3:0] sw_clean, btn_clean;
    genvar i;
    generate for (i=0; i<4; i=i+1) begin: filters
        debounce_input #(.CYCLES(DEBOUNCE_CYCLES)) ds(clk100, rst_n, sw[i], sw_clean[i]);
        debounce_input #(.CYCLES(DEBOUNCE_CYCLES)) db(clk100, rst_n, btn[i], btn_clean[i]);
    end endgenerate
    wire [7:0] flags;
    edge_ip core(.clk(clk100), .rst_n(rst_n), .signal_in({4'b0,sw_clean}),
        .rise_en(8'h0f), .fall_en(8'h0f), .clear({4'b0,btn_clean}),
        .flags(flags), .irq());
    assign led = flags[3:0];
endmodule

module debounce_input #(parameter integer CYCLES=1000000) (
    input wire clk, input wire rst_n, input wire noisy, output reg clean
);
    localparam integer WIDTH = (CYCLES < 2) ? 1 : $clog2(CYCLES);
    (* ASYNC_REG = "TRUE" *) reg sync1, sync2;
    reg [WIDTH-1:0] count;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin sync1<=0; sync2<=0; clean<=0; count<=0; end
        else begin
            sync1<=noisy; sync2<=sync1;
            if (sync2 == clean) count<=0;
            else if (count == CYCLES-1) begin clean<=sync2; count<=0; end
            else count<=count+1'b1;
        end
    end
endmodule
