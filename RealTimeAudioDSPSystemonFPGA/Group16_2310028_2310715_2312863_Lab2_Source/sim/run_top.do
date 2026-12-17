# Mo phong toan he thong lab2_top (SIM = 1).   vsim -c -do run_top.do
onbreak {resume}
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
set R ../rtl
vlog -work work +incdir+$R \
    $R/nco.v $R/sine_rom.v $R/ecg_rom.v $R/wave_shaper.v $R/noise_gen.v $R/mixer.v \
    $R/i2s_tx.v $R/i2s_rx.v $R/i2c_master_wr.v $R/codec_init.v $R/debounce.v $R/control_unit.v \
    $R/hex_display.v $R/lab2_core.v $R/fir_baseline.v $R/fir_folded.v $R/iir_baseline.v $R/iir_folded.v \
    $R/lab2_top.v models/pll_12m_sim.v models/wm8731_model.v tb_lab2_top.v
vsim -c -quiet -onfinish stop work.tb_lab2_top
run -all
quit -f
