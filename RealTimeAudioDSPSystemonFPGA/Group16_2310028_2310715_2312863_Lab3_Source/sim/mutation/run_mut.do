# Mutation test: 5 ban sao cua eq_core, moi ban co y cai mot loi, duoc chay voi 9 vector thu.
# Testbench phai bao FAIL voi moi ban loi (chung to no bat duoc loi that).
#   cd sim/mutation;  vsim -c -do run_mut.do      (hoac "do run_mut.do" trong ModelSim GUI)
#   m1  bo lam tron o ngo ra (sai nhieu nhat 1 LSB)
#   m2  dai mid lay tu khau HP250 thu nhat thay vi khau thu hai
#   m3  nham y1 thanh y2 trong biquad
#   m4  gain treble doc nham muc gain cua mid
#   m5  bo co clip cua tang ngo ra 16 bit (cac mau van dung, chi co clip bi sai)
# Bang ket qua: "so mau sai / so co clip sai" cua tung vector.
onbreak {resume}
if {![file exists out]} { file mkdir out }
if {[file exists work]} { vdel -all -lib work }
vlib work
set rep {}
foreach m {m1_bo_lam_tron_ngo_ra m2_mid_noi_sai_nguon m3_dao_y1_y2 m4_gain_treble_nham m5_bo_co_clip_ngo_ra} {
    vlog -quiet -work work +incdir+../../rtl $m/eq_core.v ../tb_eq.v
    set f [open ../vectors/list.txt r]
    set row [format "%-24s" $m]
    set bad 0
    while {[gets $f line] >= 0} {
        set name [lindex $line 0]; set n [lindex $line 1]
        vsim -quiet -onfinish stop work.tb_eq +VEC=$name +N=$n +VDIR=../vectors/
        run -all
        set e  [examine -radix decimal /tb_eq/err]
        set ce [examine -radix decimal /tb_eq/cerr]
        if {$e != 0 || $ce != 0} { incr bad }
        append row [format " %6s" "$e/$ce"]
        quit -sim
    }
    close $f
    lappend rep "$row   -> FAIL o $bad/9 vector"
}
echo "================ MUTATION TEST: so mau sai / so co clip sai tren tung vector ================"
echo [format "%-24s %6s %6s %6s %6s %6s %6s %6s %6s %6s" mutant imp0 impB+ impM- impT+ tones3 chirp fullsc music random]
foreach l $rep { echo $l }
