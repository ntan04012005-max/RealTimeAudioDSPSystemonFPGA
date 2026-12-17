# Xem tb_eq_top tren ModelSim GUI (toan he thong: eq_top + mo hinh codec + Line-in co 3 tone).
#   do gui_top.do        thu muc hien tai = sim; sau do chay python tb_eq_check.py de kiem tra out/top_frames.txt
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
set R ../rtl
vlog -work work +incdir+$R \
    $R/eq_core.v $R/eq_ctrl.v $R/eq_display.v $R/tone_gen.v $R/nco.v $R/sine_rom.v $R/debounce.v \
    $R/codec_init.v $R/i2c_master_wr.v $R/i2s_tx.v $R/i2s_rx.v $R/eq_top.v \
    models/pll_12m_sim.v models/wm8731_model.v tb_eq_top.v
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_eq_top
configure wave -namecolwidth 250 -valuecolwidth 90 -timelineunits ms -signalnamewidth 0

set T /tb_eq_top
set D /tb_eq_top/dut
add wave -divider "Nut nhan va cong tac"
add wave -radix decimal -label "canh (scene)" $T/scene
add wave -label {KEY[3:0]} $T/key
add wave -label {SW[9:0]}  $T/sw
add wave -divider "Bo dieu khien gain (0..8 = -12..+12 dB)"
add wave -radix unsigned -label "gb (bass)"   $D/gb
add wave -radix unsigned -label "gm (mid)"    $D/gm
add wave -radix unsigned -label "gt (treble)" $D/gt
add wave -divider "Duong am thanh"
add wave -format analog-step -height 70 -min -24576 -max 24576 -radix decimal -color "Gray80" -label "x (Line-in / tone)" $D/x
add wave -format analog-step -height 70 -min -24576 -max 24576 -radix decimal -color "Cyan"   -label "ra DAC (y_out)"     $D/y_out
add wave -divider "Trang thai"
add wave -label {LEDR[9:0]} $T/ledr
add wave -label "codec da cau hinh" {/tb_eq_top/ledr[0]}
run -all
wave zoom full
