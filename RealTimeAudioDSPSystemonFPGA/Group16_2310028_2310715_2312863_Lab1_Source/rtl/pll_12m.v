// 50 MHz -> 12 MHz. Xung nay vua la xung nhip he thong vua la MCLK cua codec.
// Goi truc tiep khoi PLL phan cung altera_pll cua Cyclone V (chi dung khi tong hop;
// khi mo phong dung sim/models/pll_12m_sim.v, co cung ten cong).
// timescale chi co tac dung khi mo phong: don vi 1 ns, do chinh xac 10 ps
`timescale 1ns/10ps
module pll_12m (
    input  wire refclk,   // xung vao 50 MHz (CLOCK_50)
    input  wire rst,   // = 1: khoi dong lai PLL
    output wire outclk_0,   // xung ra 12 MHz
    output wire locked   // = 1 khi PLL da khoa
);
    // Khoi PLL co san; Quartus tu tinh bo chia: N = 2, M = 12, C = 25 (VCO 300 MHz)
    altera_pll #(
        .fractional_vco_multiplier("false"),   // chi dung he so nguyen
        .reference_clock_frequency("50.0 MHz"),   // tan so vao
        .operation_mode("direct"),   // che do hoi tiep don gian
        .number_of_clocks(1),   // chi dung 1 dau ra
        // dau ra 0: 12 MHz, khong dich pha, duty 50 %
        .output_clock_frequency0("12.000000 MHz"), .phase_shift0("0 ps"),  .duty_cycle0(50),
        // dau ra 1..17 khong dung (de 0 MHz)
        .output_clock_frequency1("0 MHz"),  .phase_shift1("0 ps"),  .duty_cycle1(50),
        .output_clock_frequency2("0 MHz"),  .phase_shift2("0 ps"),  .duty_cycle2(50),
        .output_clock_frequency3("0 MHz"),  .phase_shift3("0 ps"),  .duty_cycle3(50),
        .output_clock_frequency4("0 MHz"),  .phase_shift4("0 ps"),  .duty_cycle4(50),
        .output_clock_frequency5("0 MHz"),  .phase_shift5("0 ps"),  .duty_cycle5(50),
        .output_clock_frequency6("0 MHz"),  .phase_shift6("0 ps"),  .duty_cycle6(50),
        .output_clock_frequency7("0 MHz"),  .phase_shift7("0 ps"),  .duty_cycle7(50),
        .output_clock_frequency8("0 MHz"),  .phase_shift8("0 ps"),  .duty_cycle8(50),
        .output_clock_frequency9("0 MHz"),  .phase_shift9("0 ps"),  .duty_cycle9(50),
        .output_clock_frequency10("0 MHz"), .phase_shift10("0 ps"), .duty_cycle10(50),
        .output_clock_frequency11("0 MHz"), .phase_shift11("0 ps"), .duty_cycle11(50),
        .output_clock_frequency12("0 MHz"), .phase_shift12("0 ps"), .duty_cycle12(50),
        .output_clock_frequency13("0 MHz"), .phase_shift13("0 ps"), .duty_cycle13(50),
        .output_clock_frequency14("0 MHz"), .phase_shift14("0 ps"), .duty_cycle14(50),
        .output_clock_frequency15("0 MHz"), .phase_shift15("0 ps"), .duty_cycle15(50),
        .output_clock_frequency16("0 MHz"), .phase_shift16("0 ps"), .duty_cycle16(50),
        .output_clock_frequency17("0 MHz"), .phase_shift17("0 ps"), .duty_cycle17(50),
        .pll_type("General"),
        .pll_subtype("General")
    ) altera_pll_i (   // altera_pll_i = ten dat cho khoi PLL nay
        .rst      (rst),
        .outclk   ({outclk_0}),   // chi noi dau ra so 0
        .locked   (locked),
        .fboutclk (),   // khong dung
        .fbclk    (1'b0),   // khong dung hoi tiep ngoai
        .refclk   (refclk)
    );
endmodule
