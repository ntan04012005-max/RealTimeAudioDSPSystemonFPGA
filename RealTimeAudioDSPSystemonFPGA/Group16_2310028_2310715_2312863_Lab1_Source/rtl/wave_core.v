// Loi xu ly: NCO -> tao dang song, cung voi nguon nhieu, dua vao bo tron.
// Moi khi co `tick`, sau vai clk se co mot mau 24 bit moi.
module wave_core (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               tick,   // nhip mau 48 kHz tu i2s_tx
    input  wire        [31:0] wave_inc,   // buoc pha song
    input  wire        [2:0]  wave_sel,   // chon song
    input  wire        [6:0]  duty_pct,   // duty song vuong
    input  wire        [4:0]  amp,   // bien do song
    input  wire               noise_en,   // bat nhieu
    input  wire               noise_type,   // loai nhieu
    input  wire        [31:0] noise_inc,   // buoc pha nhieu
    input  wire        [4:0]  namp,   // bien do nhieu
    output wire        [23:0] sample,   // mau gui codec
    output wire               clipped,   // co bao hoa
    output wire signed [15:0] dbg_wave,   // mau song truoc khi tron (de xem khi mo phong)
    output wire signed [15:0] dbg_noise   // mau nhieu truoc khi tron
);
    wire [31:0] phase;

    // NCO cua song: cong wave_inc moi tick (wrap khong dung)
    nco u_nco (
        .clk(clk), .rst_n(rst_n), .en(tick), .inc(wave_inc),
        .phase(phase), .wrap()
    );

    // Doi pha thanh dang song
    wave_shaper u_shape (
        .clk(clk), .phase(phase), .sel(wave_sel), .duty_pct(duty_pct), .wave(dbg_wave)
    );

    // Nguon nhieu (co NCO rieng)
    noise_gen u_noise (
        .clk(clk), .rst_n(rst_n), .tick(tick), .noise_inc(noise_inc),
        .noise_type(noise_type), .noise(dbg_noise)
    );

    // Tron song + nhieu, bao hoa, ra 24 bit
    mixer u_mix (
        .clk(clk), .wave(dbg_wave), .noise(dbg_noise), .amp(amp), .namp(namp),
        .noise_en(noise_en), .sample(sample), .clipped(clipped)
    );
endmodule
