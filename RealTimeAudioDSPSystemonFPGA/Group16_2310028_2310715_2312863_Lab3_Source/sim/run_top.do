# Mo phong toan he thong eq_top (SIM = 1).   vsim -c -do run_top.do   roi chay   python tb_eq_check.py
onbreak {resume}
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
set R ../rtl
vlog -work work +incdir+$R \
    $R/eq_core.v $R/eq_ctrl.v $R/eq_display.v $R/tone_gen.v $R/nco.v $R/sine_rom.v $R/debounce.v \
    $R/codec_init.v $R/i2c_master_wr.v $R/i2s_tx.v $R/i2s_rx.v $R/eq_top.v \
    models/pll_12m_sim.v models/wm8731_model.v tb_eq_top.v
vsim -c -quiet -onfinish stop work.tb_eq_top
run -all
quit -f
