# 7-segment display: bcd shows the decimal digits (one hex digit per decimal
# digit); hex5..hex0 are the active-low segment patterns sent to the board.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_hex_display
configure wave -signalnamewidth 1
add wave -divider "Inputs"
add wave -radix unsigned /tb_hex_display/value /tb_hex_display/target
add wave -divider "Inside"
add wave -radix hexadecimal /tb_hex_display/dut/bcd
add wave -divider "Segments (active low)"
add wave -radix binary /tb_hex_display/hex5 /tb_hex_display/hex4 /tb_hex_display/hex3 /tb_hex_display/hex2 /tb_hex_display/hex1 /tb_hex_display/hex0
run -all
catch {wave zoom full}
