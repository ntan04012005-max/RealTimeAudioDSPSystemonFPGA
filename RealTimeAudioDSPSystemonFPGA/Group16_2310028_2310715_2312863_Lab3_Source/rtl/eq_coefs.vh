// TU DONG SINH boi scripts/eq_gen.py - khong sua tay.
// Equalizer 3 dai, Linkwitz-Riley bac 4 tai 250 Hz va 4000 Hz, fs 48000 Hz.
// eq_coef(5*s + k): khau s = 0..8, k: 0 b0, 1 b1, 2 b2, 3 -a1, 4 -a2; Q2.24 (27 bit)
function signed [26:0] eq_coef(input integer i);
    case (i)
        0: eq_coef = 27'sd4390;   // bass LP250 #1 b0
        1: eq_coef = 27'sd8780;   // bass LP250 #1 b1
        2: eq_coef = 27'sd4390;   // bass LP250 #1 b2
        3: eq_coef = 27'sd32778116;   // bass LP250 #1 -a1
        4: eq_coef = -27'sd16018459;   // bass LP250 #1 -a2
        5: eq_coef = 27'sd4390;   // bass LP250 #2 b0
        6: eq_coef = 27'sd8780;   // bass LP250 #2 b1
        7: eq_coef = 27'sd4390;   // bass LP250 #2 b2
        8: eq_coef = 27'sd32778116;   // bass LP250 #2 -a1
        9: eq_coef = -27'sd16018459;   // bass LP250 #2 -a2
        10: eq_coef = 27'sd8012668;   // bass AP4k b0
        11: eq_coef = -27'sd21468670;   // bass AP4k b1
        12: eq_coef = 27'sd16777216;   // bass AP4k b2
        13: eq_coef = 27'sd21468670;   // bass AP4k -a1
        14: eq_coef = -27'sd8012668;   // bass AP4k -a2
        15: eq_coef = 27'sd16393448;   // HP250 #1 b0
        16: eq_coef = -27'sd32786895;   // HP250 #1 b1
        17: eq_coef = 27'sd16393448;   // HP250 #1 b2
        18: eq_coef = 27'sd32778116;   // HP250 #1 -a1
        19: eq_coef = -27'sd16018459;   // HP250 #1 -a2
        20: eq_coef = 27'sd16393448;   // HP250 #2 b0
        21: eq_coef = -27'sd32786895;   // HP250 #2 b1
        22: eq_coef = 27'sd16393448;   // HP250 #2 b2
        23: eq_coef = 27'sd32778116;   // HP250 #2 -a1
        24: eq_coef = -27'sd16018459;   // HP250 #2 -a2
        25: eq_coef = 27'sd830304;   // mid LP4k #1 b0
        26: eq_coef = 27'sd1660607;   // mid LP4k #1 b1
        27: eq_coef = 27'sd830304;   // mid LP4k #1 b2
        28: eq_coef = 27'sd21468670;   // mid LP4k #1 -a1
        29: eq_coef = -27'sd8012668;   // mid LP4k #1 -a2
        30: eq_coef = 27'sd830304;   // mid LP4k #2 b0
        31: eq_coef = 27'sd1660607;   // mid LP4k #2 b1
        32: eq_coef = 27'sd830304;   // mid LP4k #2 b2
        33: eq_coef = 27'sd21468670;   // mid LP4k #2 -a1
        34: eq_coef = -27'sd8012668;   // mid LP4k #2 -a2
        35: eq_coef = 27'sd11564638;   // treble HP4k #1 b0
        36: eq_coef = -27'sd23129277;   // treble HP4k #1 b1
        37: eq_coef = 27'sd11564638;   // treble HP4k #1 b2
        38: eq_coef = 27'sd21468670;   // treble HP4k #1 -a1
        39: eq_coef = -27'sd8012668;   // treble HP4k #1 -a2
        40: eq_coef = 27'sd11564638;   // treble HP4k #2 b0
        41: eq_coef = -27'sd23129277;   // treble HP4k #2 b1
        42: eq_coef = 27'sd11564638;   // treble HP4k #2 b2
        43: eq_coef = 27'sd21468670;   // treble HP4k #2 -a1
        44: eq_coef = -27'sd8012668;   // treble HP4k #2 -a2
        default: eq_coef = 27'sd0;
    endcase
endfunction

// eq_gain(idx): idx 0..8 = -12 .. +12 dB, moi nac 3 dB; khong dau Q4.12 (16 bit)
function [15:0] eq_gain(input integer i);
    case (i)
        0: eq_gain = 16'd1029;   // -12 dB
        1: eq_gain = 16'd1453;   // -9 dB
        2: eq_gain = 16'd2053;   // -6 dB
        3: eq_gain = 16'd2900;   // -3 dB
        4: eq_gain = 16'd4096;   // +0 dB
        5: eq_gain = 16'd5786;   // +3 dB
        6: eq_gain = 16'd8173;   // +6 dB
        7: eq_gain = 16'd11544;   // +9 dB
        8: eq_gain = 16'd16306;   // +12 dB
        default: eq_gain = 16'd4096;
    endcase
endfunction
