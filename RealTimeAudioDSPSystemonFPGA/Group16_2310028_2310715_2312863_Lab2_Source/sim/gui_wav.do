# Xem tb_wav tren ModelSim GUI (file WAV qua 4 bo loc).
#   do gui_wav.do                    -> toan canh ca 2 s
#   set view fir_fold; do gui_wav.do -> mot truong hop, phong to doan 1600-1610 ms
#   cac truong hop: fir_base fir_fold iir_base iir_fold; detail = xem tung clk trong mot chu ky mau
if {![info exists view]} { set view all }
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
vlog -work work +incdir+../rtl ../rtl/fir_baseline.v ../rtl/fir_folded.v ../rtl/iir_baseline.v ../rtl/iir_folded.v tb_wav.v
catch {quit -sim}
vsim -onfinish stop -voptargs=+acc work.tb_wav
configure wave -namecolwidth 260 -valuecolwidth 70 -timelineunits ms -signalnamewidth 0

proc an {sig label color {h 110}} {
    add wave -format analog-step -height $h -min -24576 -max 24576 -radix decimal -color $color -label $label $sig
}
set T /tb_wav
if {$view eq "detail"} {
    add wave -divider "Mot chu ky mau (16 clk)"
    add wave -label clk $T/clk
    add wave -label "en (mau moi)" $T/en
    add wave -radix decimal -label "x" $T/x
    add wave -divider "FIR goc: 64 bo nhan, xong sau 1 clk"
    add wave -label valid $T/v_fb
    add wave -radix decimal -label "y FIR goc" $T/y_fir_base
    add wave -divider "FIR gap (FOLD=8): 8 bo nhan x 8 nhip"
    add wave -radix unsigned -label "nhip c" $T/u_ff/c
    add wave -label run $T/u_ff/run
    add wave -radix decimal -label {acc[0] (MAC 0)} $T/u_ff/acc\[0\]
    add wave -label valid $T/v_ff
    add wave -radix decimal -label "y FIR gap" $T/y_fir_fold
    add wave -divider "IIR goc: 10 bo nhan"
    add wave -label valid $T/v_ib
    add wave -radix decimal -label "y IIR goc" $T/y_iir_base
    add wave -divider "IIR gap: 1 bo nhan x 10 nhip"
    add wave -radix unsigned -label "khau sec" $T/u_if/sec
    add wave -radix unsigned -label "phep nhan k" $T/u_if/k
    add wave -radix decimal -label "acc" $T/u_if/acc
    add wave -label valid $T/v_if
    add wave -radix decimal -label "y IIR gap" $T/y_iir_fold
} elseif {$view eq "all"} {
    add wave -divider "Truoc khi loc"
    an $T/clean "Am thanh goc sach (tham chieu)" "Spring Green"  54
    an $T/x     "x = WAV co nhieu (vao bo loc)"  "Gray80"       54
    add wave -divider "FIR 64 tap"
    an $T/exp_fir    "FIR mong muon (Python)"  "Orange" 54
    an $T/y_fir_base "FIR goc (ModelSim)"      "Cyan"   54
    an $T/y_fir_fold "FIR gap (ModelSim)"      "Cyan"   54
    add wave -divider "IIR Butterworth bac 4"
    an $T/exp_iir    "IIR mong muon (Python)"  "Orange" 54
    an $T/y_iir_base "IIR goc (ModelSim)"      "Cyan"   54
    an $T/y_iir_fold "IIR gap (ModelSim)"      "Cyan"   54
    add wave -divider "So mau sai"
    add wave -radix decimal -label "sai FIR goc" $T/err_fb
    add wave -radix decimal -label "sai FIR gap" $T/err_ff
    add wave -radix decimal -label "sai IIR goc" $T/err_ib
    add wave -radix decimal -label "sai IIR gap" $T/err_if
} else {
    switch $view {
        fir_base { set y y_fir_base; set e exp_fir; set d d_fir_base; set c err_fb; set n "FIR goc" }
        fir_fold { set y y_fir_fold; set e exp_fir; set d d_fir_fold; set c err_ff; set n "FIR gap" }
        iir_base { set y y_iir_base; set e exp_iir; set d d_iir_base; set c err_ib; set n "IIR goc" }
        iir_fold { set y y_iir_fold; set e exp_iir; set d d_iir_fold; set c err_if; set n "IIR gap" }
    }
    add wave -divider "$n - truoc khi loc"
    an $T/x  "x = WAV co nhieu (vao)"      "Gray80" 150
    add wave -divider "$n - sau khi loc"
    an $T/$e "$n: mong muon (Python)"      "Orange" 150
    an $T/$y "$n: dau ra RTL (ModelSim)"   "Cyan"   150
    add wave -divider "$n - so sanh"
    add wave -radix decimal -label "RTL - mong muon" $T/$d
    add wave -radix decimal -label "so mau sai" $T/$c
}
run -all
switch $view {
    all     { wave zoom full }
    detail  { wave zoom range 1600004us 1600030us }
    default { wave zoom range 1600ms 1610ms }
}
