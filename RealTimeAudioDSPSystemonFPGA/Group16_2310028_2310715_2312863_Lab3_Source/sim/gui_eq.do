# Xem tb_eq tren ModelSim GUI (eq_core voi mot vector thu).   thu muc hien tai = sim
#   do gui_eq.do                          -> music: 2 s nhac thu, gain doi moi 0.5 s
#   set view tones3; do gui_eq.do         -> 100 Hz + 1 kHz + 10 kHz, 7 cach chinh gain
#   set view detail; do gui_eq.do         -> lich tinh tung clock cua mot mau (sec / k / g, 49 clk)
#   set view detail_end; do gui_eq.do     -> khau cuoi + pha gain cua mot mau, doc duoc gia tri
#   set view pass_all; do gui_eq.do       -> chay lan luot 9 vector (cua so transcript: cac dong PASS)
# Trong testbench cu 64 clk (640 ns) co mot mau moi, nen 1 ms mo phong = 1562 mau am thanh.
if {![info exists view]} { set view music }
if {![file exists out]}  { file mkdir out }
if {![file exists work]} { vlib work }
vlog -work work +incdir+../rtl ../rtl/eq_core.v tb_eq.v
catch {quit -sim}

if {$view eq "pass_all"} {
    set f [open vectors/list.txt r]
    set sum {}
    set npass 0
    while {[gets $f line] >= 0} {
        set name [lindex $line 0]
        set n    [lindex $line 1]
        vsim -quiet -onfinish stop work.tb_eq +VEC=$name +N=$n
        run -all
        set e  [examine -radix decimal /tb_eq/err]
        set ce [examine -radix decimal /tb_eq/cerr]
        set c  [examine -radix decimal /tb_eq/cnt]
        set ok [expr {$e == 0 && $ce == 0 && $c == $n}]
        incr npass $ok
        lappend sum [format "%-20s %7d mau   ra %7d mau   sai %d   sai co clip %d   %s" $name $n $c $e $ce [expr {$ok ? "PASS" : "FAIL"}]]
        quit -sim
    }
    close $f
    echo "=================== TONG KET eq_core: so sanh tung mau voi mo hinh Python ==================="
    foreach l $sum { echo $l }
    echo "=================== $npass / [llength $sum] vector PASS ==================="
    return
}

switch $view {
    music   { set vec music;  set n 96000 }
    default { set vec tones3; set n 33600 }
}
vsim -onfinish stop -voptargs=+acc work.tb_eq +VEC=$vec +N=$n
configure wave -namecolwidth 250 -valuecolwidth 80 -timelineunits us -signalnamewidth 0

proc an {sig label color {h 70} {lim 24576}} {
    add wave -format analog-step -height $h -min -$lim -max $lim -radix decimal -color $color -label $label $sig
}
set T /tb_eq
set D /tb_eq/dut
set B 12582912
if {$view eq "music" || $view eq "tones3"} {
    add wave -divider "Vao"
    an $T/x "x (am thanh vao)" "Gray80" 70
    add wave -divider "Nut chinh (0..8 = -12..+12 dB, 4 = 0 dB)"
    add wave -radix unsigned -label "gb (bass)"   $T/gb
    add wave -radix unsigned -label "gm (mid)"    $T/gm
    add wave -radix unsigned -label "gt (treble)" $T/gt
    add wave -divider "3 dai tach ra (truoc khi nhan gain)"
    an "$D/y1\[2\]" "bass  < 250 Hz"      "Cornflower Blue" 55 $B
    an "$D/y1\[6\]" "mid 250 Hz - 4 kHz"  "Spring Green"    55 $B
    an "$D/y1\[8\]" "treble > 4 kHz"      "Orange"          55 $B
    add wave -divider "Ra"
    an $T/y_exp "y mong muon (Python)" "Orange" 70
    an $T/y     "y RTL (ModelSim)"     "Cyan"   70
    add wave -divider "So sanh"
    add wave -radix decimal -label "y RTL - y mong muon" $T/y_diff
    add wave -radix decimal -label "so mau sai" $T/err
    add wave -label "clip" $T/clip
} else {
    add wave -divider "Mot mau vao"
    add wave -label clk $T/clk
    add wave -label "en (mau moi)" $T/en
    add wave -radix decimal -label x $T/x
    add wave -radix unsigned -label "gb (bass)"   $T/gb
    add wave -radix unsigned -label "gm (mid)"    $T/gm
    add wave -radix unsigned -label "gt (treble)" $T/gt
    add wave -divider "Lich gap: 1 bo nhan"
    add wave -label run $D/run
    add wave -radix unsigned -label "khau sec (0..8)" $D/sec
    add wave -radix unsigned -label "phep nhan k (0..4)" $D/k
    add wave -label "pha gain gph" $D/gph
    add wave -radix unsigned -label "gain g (0..2)" $D/g
    add wave -radix decimal -label "he so coef" $D/coef
    add wave -radix decimal -label "toan hang opnd" $D/opnd
    add wave -radix decimal -label "acc" $D/acc
    add wave -divider "Ra"
    add wave -label valid $T/valid
    add wave -radix decimal -label "y RTL" $T/y
    add wave -radix decimal -label "y mong muon" $T/y_exp
}
run -all
switch $view {
    detail     { wave zoom range 3200.04us 3200.62us }
    detail_end { wave zoom range 3200.46us 3200.62us }
    default    { wave zoom full }
}
