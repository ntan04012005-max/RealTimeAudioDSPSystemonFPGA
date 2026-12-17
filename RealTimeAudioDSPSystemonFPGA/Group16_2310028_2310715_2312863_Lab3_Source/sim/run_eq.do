# Bien dich eq_core va chay tb_eq voi tat ca vector thu.
#   vsim -c -do run_eq.do        (thu muc hien tai = sim)
onbreak {resume}
if {![file exists out]}  { file mkdir out }
if {[file exists work]} { vdel -all -lib work }
vlib work
vlog -work work +incdir+../rtl ../rtl/eq_core.v tb_eq.v

set f [open vectors/list.txt r]
while {[gets $f line] >= 0} {
    set name [lindex $line 0]
    set n    [lindex $line 1]
    vsim -c -quiet -onfinish stop work.tb_eq +VEC=$name +N=$n
    run -all
    quit -sim
}
close $f
quit -f
