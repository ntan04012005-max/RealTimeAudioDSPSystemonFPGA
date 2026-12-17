# Xem mo phong toan he thong tb_lab2_top tren ModelSim GUI.   do gui_top.do
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
set R ../rtl
vlog -quiet -work work +incdir+$R \
    $R/nco.v $R/sine_rom.v $R/ecg_rom.v $R/wave_shaper.v $R/noise_gen.v $R/mixer.v \
    $R/i2s_tx.v $R/i2s_rx.v $R/i2c_master_wr.v $R/codec_init.v $R/debounce.v $R/control_unit.v \
    $R/hex_display.v $R/lab2_core.v $R/fir_baseline.v $R/fir_folded.v $R/iir_baseline.v $R/iir_folded.v \
    $R/lab2_top.v models/pll_12m_sim.v models/wm8731_model.v tb_lab2_top.v
catch {quit -sim}
vsim -quiet -onfinish stop -voptargs=+acc work.tb_lab2_top
configure wave -namecolwidth 250 -valuecolwidth 90 -timelineunits ms -signalnamewidth 0
set T /tb_lab2_top
add wave -divider "Kich ban"
add wave -radix decimal -label "canh (scene)" $T/scene
add wave -radix binary -label {SW[9:0]} $T/sw
add wave -radix binary -label {KEY[3:0]} $T/key
add wave -divider "Tin hieu"
add wave -format analog-step -height 90 -min -32768 -max 32767 -radix decimal -color "Gray80" -label "x: vao bo loc" $T/dut/x
add wave -format analog-step -height 90 -min -32768 -max 32767 -radix decimal -color "Cyan" -label "y: ra codec" $T/dut/y_sel
add wave -divider "Trang thai"
add wave -label "codec cau hinh xong (LEDR0)" $T/dut/cfg_done
add wave -label "loi I2C (LEDR1)" $T/dut/cfg_nack
add wave -label "ban gap (LEDR7)" $T/dut/folded
add wave -label "Line-in (LEDR8)" $T/dut/src_ext
add wave -label "goc khac gap (LEDR9)" $T/dut/mismatch
run -all
wave zoom full
