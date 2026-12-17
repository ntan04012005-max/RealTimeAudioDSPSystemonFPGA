# Xem tb_i2s_rx tren ModelSim GUI (khoi thu Line-in).   do gui_i2s_rx.do
if {![file exists work]} { vlib work }
vlog -work work ../rtl/i2s_tx.v ../rtl/i2s_rx.v tb_i2s_rx.v
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_i2s_rx
configure wave -namecolwidth 230 -valuecolwidth 90 -timelineunits us -signalnamewidth 0
set T /tb_i2s_rx
add wave -divider "Codec -> FPGA (chan I2S)"
add wave -label "BCLK 2,4 MHz" $T/bclk
add wave -label "LRCK (0 = trai)" $T/lrck
add wave -label "ADCDAT" $T/adcdat
add wave -radix hexadecimal -label "tu codec dang gui" $T/word
add wave -divider "Ben trong i2s_rx"
add wave -label "canh len BCLK (tre 2 clk)" $T/u_rx/rise_d(1)
add wave -radix unsigned -label "so bit da nhan" $T/u_rx/nbits
add wave -radix hexadecimal -label "thanh ghi dich sh" $T/u_rx/sh
add wave -divider "Ngo ra"
add wave -label "valid_l" $T/valid_l
add wave -radix hexadecimal -label "left (24 bit)" $T/left
add wave -radix hexadecimal -label "right (24 bit)" $T/right
run -all
wave zoom range 20.5us 42.5us
