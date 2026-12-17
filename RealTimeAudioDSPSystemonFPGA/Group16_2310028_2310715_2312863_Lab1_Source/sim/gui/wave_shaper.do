# Waveform shaper: "wave (analog)" shows sine, square, triangle, sawtooth and ECG
# one after another, then the square wave at 5 duty settings.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_wave_shaper
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave /tb_wave_shaper/clk
add wave -radix unsigned /tb_wave_shaper/sel /tb_wave_shaper/duty
add wave -radix hexadecimal /tb_wave_shaper/phase
add wave -format analog-step -height 60 -min 0 -max 4294967295 -radix unsigned -label "phase (analog)" /tb_wave_shaper/phase
add wave -divider "Inside"
add wave -radix decimal /tb_wave_shaper/dut/sine_q /tb_wave_shaper/dut/ecg_q /tb_wave_shaper/dut/sq_r
add wave -radix unsigned /tb_wave_shaper/dut/duty_thr
add wave -divider "Output"
add wave -radix decimal /tb_wave_shaper/wave
add wave -format analog-step -height 140 -min -32768 -max 32767 -radix decimal -label "wave (analog)" /tb_wave_shaper/wave
run -all
catch {wave zoom full}
