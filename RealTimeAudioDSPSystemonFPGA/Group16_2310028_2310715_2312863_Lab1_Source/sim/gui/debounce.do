# Debounce: btn_n bounces, level changes only once the input is stable,
# press = one pulse per real press plus auto-repeat pulses during the long hold.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_debounce
configure wave -signalnamewidth 1
add wave -divider "Input"
add wave /tb_debounce/clk /tb_debounce/rst_n /tb_debounce/btn_n
add wave -divider "Inside"
add wave /tb_debounce/dut/s1
add wave -radix unsigned /tb_debounce/dut/stab_cnt /tb_debounce/dut/hold_cnt
add wave -divider "Outputs"
add wave /tb_debounce/level /tb_debounce/press
add wave -radix decimal /tb_debounce/presses
run -all
catch {wave zoom full}
