# Noise generator: white noise updated fast, white noise updated slowly
# (visible flat steps), then a 3 kHz tone.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_noise
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave /tb_noise/clk /tb_noise/rst_n /tb_noise/tick /tb_noise/ntype
add wave -radix unsigned /tb_noise/ninc
add wave -divider "Inside"
add wave -radix hexadecimal /tb_noise/dut/lfsr
add wave /tb_noise/dut/nwrap
add wave -radix decimal /tb_noise/dut/held
add wave -divider "Output"
add wave -radix decimal /tb_noise/noise
add wave -format analog-step -height 140 -min -32768 -max 32767 -radix decimal -label "noise (analog)" /tb_noise/noise
run -all
catch {wave zoom full}
