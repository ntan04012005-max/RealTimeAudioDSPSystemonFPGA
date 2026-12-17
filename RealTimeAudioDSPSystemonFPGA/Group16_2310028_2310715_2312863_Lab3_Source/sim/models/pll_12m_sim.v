`timescale 1ns/1ps
// Mo hinh mo phong thay cho rtl/pll_12m.v (cung ten module va cac cong):
// clock 12 MHz, bao da khoa sau 1 us.
module pll_12m (
    input  wire refclk,
    input  wire rst,
    output reg  outclk_0,
    output reg  locked
);
    initial begin
        outclk_0 = 1'b0;
        locked   = 1'b0;
        #1000 locked = 1'b1;
    end
    always #41.6667 outclk_0 = ~outclk_0;
endmodule
