# Whole system (takes about a minute). The analog rows are the "oscilloscope":
# "sample to I2S" is what the FPGA sends, "decoded by codec" is what the WM8731
# model rebuilds from the serial line.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_top
configure wave -signalnamewidth 1
add wave -divider "Board inputs"
add wave -radix binary /tb_top/KEY /tb_top/SW
add wave -divider "Board outputs"
add wave -radix binary /tb_top/LEDR
add wave -radix unsigned /tb_top/dut/disp_target /tb_top/dut/disp_value
add wave -divider "Codec pins"
add wave /tb_top/FPGA_I2C_SCLK /tb_top/FPGA_I2C_SDAT
add wave /tb_top/AUD_BCLK /tb_top/AUD_DACLRCK /tb_top/AUD_DACDAT
add wave -divider "Inside"
add wave /tb_top/dut/rst_n /tb_top/dut/cfg_done /tb_top/dut/tick
add wave -format analog-step -height 55  -min -32768   -max 32767   -radix decimal -label "wave (shaper)"    /tb_top/dut/u_core/dbg_wave
add wave -format analog-step -height 55  -min -32768   -max 32767   -radix decimal -label "noise"            /tb_top/dut/u_core/dbg_noise
add wave -format analog-step -height 85  -min -8388608 -max 8388607 -radix decimal -label "sample to I2S"    /tb_top/dut/sample
add wave -format analog-step -height 85  -min -8388608 -max 8388607 -radix decimal -label "decoded by codec" /tb_top/codec/last_left
run -all
catch {wave zoom full}
