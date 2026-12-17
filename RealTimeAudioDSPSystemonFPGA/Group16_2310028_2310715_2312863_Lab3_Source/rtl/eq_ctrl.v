// Luu muc gain cua 3 dai, chinh bang nut nhan.
//   band: 00 bass, 01 mid, 10 treble, 11 ca ba dai cung luc
//   up / down: tang / giam mot nac 3 dB (muc gain 0..8 = -12..+12 dB, cham bien thi dung)
//   flat: dua ca ba dai ve 0 dB (muc 4)
module eq_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] band,
    input  wire       up,        // xung 1 clk tu cac khoi loc doi phim
    input  wire       down,
    input  wire       flat,
    output reg  [3:0] gb,        // muc gain bass
    output reg  [3:0] gm,        // muc gain mid
    output reg  [3:0] gt         // muc gain treble
);
    wire sel_b = (band == 2'b00) | (band == 2'b11);
    wire sel_m = (band == 2'b01) | (band == 2'b11);
    wire sel_t = (band == 2'b10) | (band == 2'b11);

    function [3:0] step(input [3:0] v, input inc);
        if (inc) step = (v < 4'd8) ? v + 1'b1 : v;
        else     step = (v > 4'd0) ? v - 1'b1 : v;
    endfunction

    always @(posedge clk) begin
        if (!rst_n || flat) begin
            gb <= 4'd4; gm <= 4'd4; gt <= 4'd4;
        end else if (up || down) begin
            if (sel_b) gb <= step(gb, up);
            if (sel_m) gm <= step(gm, up);
            if (sel_t) gt <= step(gt, up);
        end
    end
endmodule
