# Bien dich 4 bo loc va chay tb_filters voi moi bo tin hieu thu.
#   vsim -c -do run_filters.do        (thu muc hien tai = sim)
onbreak {resume}
if {![file exists out]}  { file mkdir out }
if {[file exists work]} { vdel -all -lib work }
vlib work
vlog -work work +incdir+../rtl ../rtl/fir_baseline.v ../rtl/fir_folded.v ../rtl/iir_baseline.v ../rtl/iir_folded.v tb_filters.v

set f [open vectors/list.txt r]
while {[gets $f line] >= 0} {
    set name [lindex $line 0]
    set n    [lindex $line 1]
    vsim -c -quiet -onfinish stop work.tb_filters +VEC=$name +N=$n
    run -all
    quit -sim
}
close $f

# quet he so gap cua FIR (FOLD = 1 .. 64 deu phai cho cung ket qua)
foreach fold {1 2 4 16 32 64} {
    vsim -c -quiet -onfinish stop -GFOLD=$fold -GGAP=[expr {$fold + 10}] work.tb_filters +VEC=sine1k_tone5k +N=4800
    run -all
    quit -sim
}
quit -f
