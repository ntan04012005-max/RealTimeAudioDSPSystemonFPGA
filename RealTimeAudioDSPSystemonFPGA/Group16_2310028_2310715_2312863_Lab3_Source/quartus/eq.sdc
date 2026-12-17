# Clock 50 MHz cua board; clock ra cua PLL (12 MHz) duoc tu dong suy ra.
create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]
derive_pll_clocks
derive_clock_uncertainty

# Ngo vao do nguoi bam va den trang thai cham: khong can kiem tra timing.
set_false_path -from [get_ports {KEY[*] SW[*] AUD_ADCDAT FPGA_I2C_SDAT}]
set_false_path -to   [get_ports {LEDR[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*]}]
# Giao tiep codec: BCLK 2.4 MHz / I2C 100 kHz do thanh ghi trong cung mien 12 MHz
# tao ra, nen con du hang tram ns tai chan codec.
set_false_path -to   [get_ports {AUD_XCK AUD_BCLK AUD_DACDAT AUD_DACLRCK AUD_ADCLRCK FPGA_I2C_SCLK FPGA_I2C_SDAT}]
