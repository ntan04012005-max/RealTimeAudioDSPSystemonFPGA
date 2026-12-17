# I2S: zoom to about 25 us to see one frame: LRCK low = left word, high = right
# word, 25 BCLK per channel, DACDAT changes when BCLK falls.
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_i2s_tx
configure wave -signalnamewidth 1
add wave -divider "Counters"
add wave /tb_i2s_tx/clk /tb_i2s_tx/rst_n
add wave -radix unsigned /tb_i2s_tx/dut/ph /tb_i2s_tx/dut/slot
add wave /tb_i2s_tx/dut/ch
add wave -divider "I2S lines"
add wave /tb_i2s_tx/bclk /tb_i2s_tx/lrck /tb_i2s_tx/dacdat /tb_i2s_tx/sample_req
add wave -divider "Sent vs decoded by the codec model"
add wave -radix hexadecimal /tb_i2s_tx/dut/word_l /tb_i2s_tx/codec/last_left
add wave -radix hexadecimal /tb_i2s_tx/dut/word_r /tb_i2s_tx/codec/last_right
add wave -radix decimal /tb_i2s_tx/mism
run -all
catch {wave zoom full}
