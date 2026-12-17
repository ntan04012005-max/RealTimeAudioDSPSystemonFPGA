# NCO: phase accumulator. "phase (analog)" is a sawtooth whose slope grows with
# each new frequency; "wrap" pulses once per output cycle.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_nco
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave /tb_nco/clk /tb_nco/rst_n /tb_nco/en
add wave -radix unsigned /tb_nco/inc
add wave -divider "Outputs"
add wave -radix unsigned /tb_nco/phase
add wave -format analog-step -height 90 -min 0 -max 4294967295 -radix unsigned -label "phase (analog)" /tb_nco/phase
add wave /tb_nco/wrap
run -all
catch {wave zoom full}
