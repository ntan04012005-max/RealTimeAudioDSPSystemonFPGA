// Tone thu de kiem tra equalizer bang oscilloscope (moi dai mot tone):
//   sel 00: 100 Hz (bass)   01: 1 kHz (mid)   10: 10 kHz (treble)   11: ca ba tone cung luc
// Mot tone co bien do 1/2 thang, tong ba tone la 3 x 1/4 thang. Cap nhat moi tick (48 kHz).
// Dung lai NCO va bang sine cua Lab 1:  inc = f * 89478  (round(2^32 / 48000)).
module tone_gen (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               tick,
    input  wire        [1:0]  sel,
    output reg  signed [15:0] tone
);
    wire [31:0] p1, p2, p3;
    nco n1 (.clk(clk), .rst_n(rst_n), .en(tick), .inc(32'd8947800),   .phase(p1), .wrap());   // 100 Hz
    nco n2 (.clk(clk), .rst_n(rst_n), .en(tick), .inc(32'd89478000),  .phase(p2), .wrap());   // 1 kHz
    nco n3 (.clk(clk), .rst_n(rst_n), .en(tick), .inc(32'd894780000), .phase(p3), .wrap());   // 10 kHz

    wire signed [15:0] s1, s2, s3;
    sine_rom r1 (.clk(clk), .addr(p1[31:22]), .q(s1));
    sine_rom r2 (.clk(clk), .addr(p2[31:22]), .q(s2));
    sine_rom r3 (.clk(clk), .addr(p3[31:22]), .q(s3));

    always @(posedge clk) begin
        if (!rst_n) tone <= 16'sd0;
        else case (sel)
            2'b00:   tone <= s1 >>> 1;
            2'b01:   tone <= s2 >>> 1;
            2'b10:   tone <= s3 >>> 1;
            default: tone <= (s1 >>> 2) + (s2 >>> 2) + (s3 >>> 2);
        endcase
    end
endmodule
