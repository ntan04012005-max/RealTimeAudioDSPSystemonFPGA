// Loi tin hieu Lab 1 co them bo chon nguon: bo tron cong nhieu vao
// song tu bo tao song (src_ext = 0) hoac am thanh Line-in (src_ext = 1).
// nco, wave_shaper, noise_gen va mixer la cac module Lab 1 giu nguyen.
module lab2_core (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               tick,          // xung lay mau 48 kHz
    input  wire        [31:0] wave_inc,
    input  wire        [2:0]  wave_sel,
    input  wire        [6:0]  duty_pct,
    input  wire        [4:0]  amp,
    input  wire               noise_en,
    input  wire               noise_type,
    input  wire        [31:0] noise_inc,
    input  wire        [4:0]  namp,
    input  wire               src_ext,       // 1 = dung ext_in (Line-in) thay cho bo tao song
    input  wire signed [15:0] ext_in,
    output wire        [23:0] sample,        // mau co nhieu, 24 bit (16 bit + 8 bit 0)
    output wire               clipped
);
    wire [31:0] phase;
    wire signed [15:0] wave_gen, noise;

    nco u_nco (.clk(clk), .rst_n(rst_n), .en(tick), .inc(wave_inc), .phase(phase), .wrap());
    wave_shaper u_shape (.clk(clk), .phase(phase), .sel(wave_sel), .duty_pct(duty_pct), .wave(wave_gen));
    noise_gen u_noise (.clk(clk), .rst_n(rst_n), .tick(tick), .noise_inc(noise_inc),
                       .noise_type(noise_type), .noise(noise));

    reg signed [15:0] wave_in;
    always @(posedge clk) wave_in <= src_ext ? ext_in : wave_gen;

    mixer u_mix (.clk(clk), .wave(wave_in), .noise(noise), .amp(amp), .namp(namp),
                 .noise_en(noise_en), .sample(sample), .clipped(clipped));
endmodule
