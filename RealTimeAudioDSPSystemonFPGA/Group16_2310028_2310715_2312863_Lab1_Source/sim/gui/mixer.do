# Mixer: watch over/under and the clipped sample in the overflow cases
# (the first 11 directed cases, then 3000 random ones).
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_mixer
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave /tb_mixer/clk
add wave -radix decimal /tb_mixer/wave /tb_mixer/noise
add wave -radix unsigned /tb_mixer/amp /tb_mixer/namp
add wave /tb_mixer/noise_en
add wave -divider "Inside"
add wave -radix decimal /tb_mixer/dut/w_scaled /tb_mixer/dut/n_scaled /tb_mixer/dut/sum /tb_mixer/dut/sum_div
add wave /tb_mixer/dut/over /tb_mixer/dut/under
add wave -divider "Output"
add wave -radix decimal /tb_mixer/sample
add wave /tb_mixer/clipped
run -all
catch {wave zoom full}
