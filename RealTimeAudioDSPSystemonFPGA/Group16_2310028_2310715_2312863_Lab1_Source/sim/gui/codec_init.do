# Codec setup over I2C: zoom into one write to see START, 3 bytes each with an
# ACK, STOP. codec/n_writes counts the writes the WM8731 model received (12).
onbreak {resume}
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_codec_init
configure wave -signalnamewidth 1
add wave -divider "Control"
add wave /tb_codec_init/clk /tb_codec_init/rst_n /tb_codec_init/force_nack
add wave -divider "I2C bus"
add wave /tb_codec_init/scl /tb_codec_init/sda
add wave -divider "Sequencer (codec_init)"
add wave -radix unsigned /tb_codec_init/dut/st /tb_codec_init/dut/idx
add wave -divider "I2C engine (i2c_master_wr)"
add wave -radix unsigned /tb_codec_init/dut/u_i2c/state /tb_codec_init/dut/u_i2c/byte_idx /tb_codec_init/dut/u_i2c/bit_idx
add wave -radix hexadecimal /tb_codec_init/dut/u_i2c/sh
add wave /tb_codec_init/dut/u_i2c/done /tb_codec_init/dut/u_i2c/nack
add wave -divider "Results"
add wave /tb_codec_init/done /tb_codec_init/nack_seen
add wave -radix decimal /tb_codec_init/codec/n_writes
run -all
catch {wave zoom full}
