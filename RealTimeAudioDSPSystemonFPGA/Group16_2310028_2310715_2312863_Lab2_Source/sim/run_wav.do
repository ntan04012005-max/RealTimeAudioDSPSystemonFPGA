# Phat demo_audio/demo_noisy_48k.wav qua 4 bo loc (dong lenh).  vsim -c -do run_wav.do
onbreak {resume}
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
vlog -work work +incdir+../rtl ../rtl/fir_baseline.v ../rtl/fir_folded.v ../rtl/iir_baseline.v ../rtl/iir_folded.v tb_wav.v
vsim -c -quiet work.tb_wav
run -all
quit -f
