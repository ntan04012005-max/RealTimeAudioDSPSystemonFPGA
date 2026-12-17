# Compile all RTL, simulation models and test benches into library "work".
# In ModelSim (current directory = the sim folder):   do gui/compile.do
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
set RTL ../rtl
vlog -work work \
    $RTL/nco.v $RTL/sine_rom.v $RTL/ecg_rom.v $RTL/wave_shaper.v $RTL/noise_gen.v \
    $RTL/mixer.v $RTL/wave_core.v $RTL/i2s_tx.v $RTL/i2c_master_wr.v $RTL/codec_init.v \
    $RTL/debounce.v $RTL/control_unit.v $RTL/hex_display.v $RTL/wavegen_top.v \
    models/pll_12m_sim.v models/wm8731_model.v \
    tb_nco.v tb_wave_shaper.v tb_noise.v tb_mixer.v tb_debounce.v \
    tb_control_unit.v tb_hex_display.v tb_codec_init.v tb_i2s_tx.v tb_top.v
