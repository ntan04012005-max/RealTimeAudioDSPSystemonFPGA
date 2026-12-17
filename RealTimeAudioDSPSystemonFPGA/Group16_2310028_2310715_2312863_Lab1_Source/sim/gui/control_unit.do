# Control unit: each up/down pulse changes the selected parameter, which stops
# at its limits; wave_inc = freq_hz * 89478.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_control_unit
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave /tb_control_unit/clk /tb_control_unit/rst_n /tb_control_unit/up /tb_control_unit/down /tb_control_unit/preset
add wave -radix unsigned /tb_control_unit/target /tb_control_unit/step_sel
add wave -divider "Parameters"
add wave -radix unsigned /tb_control_unit/freq_hz /tb_control_unit/amp /tb_control_unit/duty_pct /tb_control_unit/namp /tb_control_unit/nfreq_hz
add wave -divider "To the NCOs and the display"
add wave -radix unsigned /tb_control_unit/wave_inc /tb_control_unit/noise_inc
add wave -radix unsigned /tb_control_unit/disp_target /tb_control_unit/disp_value
run -all
catch {wave zoom full}
