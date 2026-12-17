// TU DONG SINH boi scripts/design_filters.py - khong sua tay.
// Butterworth bac 4, fc 1500 Hz, fs 48000 Hz, 2 khau biquad (DF-I); Q2.18 (20 bit)
// chi so = 5*khau + k, k: 0 b0, 1 b1, 2 b2, 3 -a1, 4 -a2
function signed [19:0] iir_coef(input integer i);
    case (i)
        0: iir_coef = 2134;   // khau 0 b0
        1: iir_coef = 4268;   // khau 0 b1
        2: iir_coef = 2134;   // khau 0 b2
        3: iir_coef = 435686;   // khau 0 -a1
        4: iir_coef = -182078;   // khau 0 -a2
        5: iir_coef = 2344;   // khau 1 b0
        6: iir_coef = 4687;   // khau 1 b1
        7: iir_coef = 2344;   // khau 1 b2
        8: iir_coef = 478491;   // khau 1 -a1
        9: iir_coef = -225721;   // khau 1 -a2
        default: iir_coef = 0;
    endcase
endfunction
