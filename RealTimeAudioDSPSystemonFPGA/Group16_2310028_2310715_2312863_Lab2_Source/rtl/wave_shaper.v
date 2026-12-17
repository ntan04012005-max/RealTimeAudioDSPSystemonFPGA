// Doi pha NCO thanh mot mau cua dang song duoc chon.
//   sel: 0 sine, 1 vuong, 2 tam giac, 3 rang cua, 4 ECG, 5..7 im lang
// Moi dang song la so bu 2 16 bit dao dong quanh 0. Do tre: 2 clk.
module wave_shaper (
    input  wire               clk,
    input  wire        [31:0] phase,
    input  wire        [2:0]  sel,
    input  wire        [6:0]  duty_pct,   // chi cho song vuong, 1..99 %
    output reg  signed [15:0] wave
);
    localparam signed [15:0] POS_FS = 16'sh7FFF;
    localparam signed [15:0] NEG_FS = 16'sh8001;   // -32767, doi xung voi POS_FS

    // Tra bang (tre 1 clk); 10 bit cao cua pha la dia chi bang
    wire signed [15:0] sine_q, ecg_q;
    sine_rom u_sine (.clk(clk), .addr(phase[31:22]), .q(sine_q));
    ecg_rom  u_ecg  (.clk(clk), .addr(phase[31:22]), .q(ecg_q));

    // Cac dang song tinh truc tiep tu bit pha, qua mot thanh ghi de
    // thang hang voi ngo ra ROM.
    wire [16:0] duty_thr = duty_pct * 10'd655;              // 1 % cua 2^16 khoang 655,36
    wire [15:0] tri_u    = phase[31] ? ~phase[30:15] : phase[30:15];

    reg signed [15:0] sq_r, tri_r, saw_r;
    reg        [2:0]  sel_r;
    always @(posedge clk) begin
        sq_r  <= ({1'b0, phase[31:16]} < duty_thr) ? POS_FS : NEG_FS;
        tri_r <= {~tri_u[15], tri_u[14:0]};    // nhi phan lech -> so bu 2
        saw_r <= {~phase[31], phase[30:16]};
        sel_r <= sel;
    end

    always @(posedge clk) begin
        case (sel_r)
            3'd0:    wave <= sine_q;
            3'd1:    wave <= sq_r;
            3'd2:    wave <= tri_r;
            3'd3:    wave <= saw_r;
            3'd4:    wave <= ecg_q;
            default: wave <= 16'sd0;
        endcase
    end
endmodule
